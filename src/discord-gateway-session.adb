with Ada.Exceptions;
with Ada.Calendar;
with Ada.Numerics.Float_Random;
with Ada.Strings.Fixed;
with Ada.Unchecked_Deallocation;
with Discord.Errors;
with Discord.Gateway.Close_Codes;
with Discord.Gateway.Opcodes;
with Discord.Gateway.Payloads;
with Discord.JSON;

package body Discord.Gateway.Session is
   use Ada.Strings.Unbounded;
   use type Ada.Calendar.Time;
   use type Discord.Gateway.Close_Codes.Close_Action;
   use type Discord.Gateway.Event_Sinks.Sink_Access;
   use type Discord.Gateway.Opcodes.Opcode;
   use type Discord.JSON.Value_Kind;
   use type Discord.Transport.WebSocket.Event_Kind;

   protected body Session_Control is
      procedure Prepare is
      begin
         Stop_Flag := False;
         Error_Message := Null_Unbounded_String;
         Reconnects := 0;
         Current_State := Connecting;
      end Prepare;

      procedure Request_Stop is
      begin
         Stop_Flag := True;
         if Current_State not in Stopped | Failed then
            Current_State := Stopping;
         end if;
      end Request_Stop;

      function Stop_Requested return Boolean is (Stop_Flag);

      procedure Set_State (Value : Session_State) is
      begin
         Current_State := Value;
      end Set_State;

      function State return Session_State is (Current_State);

      procedure Set_Error (Message : String) is
      begin
         Error_Message := To_Unbounded_String (Message);
      end Set_Error;

      function Last_Error return Unbounded_String is (Error_Message);

      procedure Set_Sequence (Value : Long_Long_Integer) is
      begin
         Sequence_Present := True;
         Last_Sequence := Value;
      end Set_Sequence;

      function Has_Sequence return Boolean is (Sequence_Present);
      function Sequence return Long_Long_Integer is (Last_Sequence);

      procedure Set_Session (Id : String; Resume_URL : String) is
      begin
         Current_Session := To_Unbounded_String (Id);
         Current_Resume := To_Unbounded_String (Resume_URL);
      end Set_Session;

      procedure Clear_Session is
      begin
         Current_Session := Null_Unbounded_String;
         Current_Resume := Null_Unbounded_String;
         Sequence_Present := False;
         Last_Sequence := 0;
      end Clear_Session;

      function Has_Resumable_Session return Boolean is
        (Length (Current_Session) > 0 and then Sequence_Present);
      function Session_Id return Unbounded_String is (Current_Session);
      function Resume_URL return Unbounded_String is (Current_Resume);

      procedure Note_Reconnect is
      begin
         Reconnects := Reconnects + 1;
      end Note_Reconnect;

      function Reconnect_Count return Natural is (Reconnects);

      entry Wait_Ready (Succeeded : out Boolean)
        when Current_State in Ready | Failed | Stopped
      is
      begin
         Succeeded := Current_State = Ready;
      end Wait_Ready;

      entry Wait_Stopped when Current_State in Stopped | Failed is
      begin
         null;
      end Wait_Stopped;
   end Session_Control;

   function Gateway_URI (Base : String) return String is
   begin
      if Ada.Strings.Fixed.Index (Base, "?") = 0 then
         return Base & (if Base (Base'Last) = '/' then "" else "/")
           & "?v=10&encoding=json";
      end if;
      return Base;
   end Gateway_URI;

   task body Session_Worker is
      package Random_Numbers renames Ada.Numerics.Float_Random;
      Generator : Random_Numbers.Generator;

      type Reconnect_Mode is (Resume_Session, New_Session, Fatal_Error);

      Attempt : Natural := 0;

      function Random_Duration (Minimum, Maximum : Duration)
         return Duration
      is
         Fraction : constant Float := Random_Numbers.Random (Generator);
      begin
         if Maximum <= Minimum then
            return Duration'Max (0.0, Minimum);
         end if;
         return Minimum + Duration (Fraction) * (Maximum - Minimum);
      end Random_Duration;

      procedure Interruptible_Delay (Amount : Duration) is
         Remaining : Duration := Duration'Max (0.0, Amount);
         Slice     : Duration;
      begin
         while Remaining > 0.0 and then not Control.Stop_Requested loop
            Slice := Duration'Min
              (Remaining, Duration'Max (0.001, Config.Options.Poll_Interval));
            delay Slice;
            Remaining := Remaining - Slice;
         end loop;
      end Interruptible_Delay;

      function Backoff return Duration is
         Result : Duration := Duration'Max (0.0, Config.Options.Reconnect_Min);
      begin
         for Index in 1 .. Attempt loop
            pragma Unreferenced (Index);
            exit when Result >= Config.Options.Reconnect_Max / 2;
            Result := Result * 2;
         end loop;
         return Duration'Min
           (Duration'Max (0.0, Config.Options.Reconnect_Max), Result);
      end Backoff;

      procedure Send_Heartbeat (Outstanding : in out Boolean) is
      begin
         Socket.Send_Text
           (Discord.Gateway.Payloads.Heartbeat
              (Control.Has_Sequence, Control.Sequence));
         Outstanding := True;
      end Send_Heartbeat;

      procedure Finish (State : Session_State; Message : String := "") is
      begin
         if Message'Length > 0 then
            Control.Set_Error (Message);
         end if;
         Control.Set_State (State);
      end Finish;
   begin
      Random_Numbers.Reset (Generator);

      Main_Loop : loop
         if Control.Stop_Requested then
            Finish (Stopped);
            exit Main_Loop;
         end if;

         Control.Set_State (Connecting);

         declare
            Mode                  : Reconnect_Mode := Resume_Session;
            Immediate_Reconnect   : Boolean := False;
            Leave_Connection      : Boolean := False;
            Heartbeat_Active      : Boolean := False;
            Heartbeat_Outstanding : Boolean := False;
            Heartbeat_Interval    : Duration := 0.0;
            Next_Heartbeat        : Ada.Calendar.Time := Ada.Calendar.Clock;
         begin
            Socket.Connect
              (Gateway_URI
                 ((if Control.Has_Resumable_Session
                   and then Length (Control.Resume_URL) > 0
                   then To_String (Control.Resume_URL)
                   else To_String (Config.Gateway_URL))));
            Control.Set_State (Awaiting_Hello);

            Connection_Loop : loop
               if Control.Stop_Requested then
                  exit Connection_Loop;
               end if;

               declare
                  Item      : Discord.Transport.WebSocket.Event;
                  Available : Boolean;
               begin
                  Socket.Poll
                    (Item,
                     Available,
                     Duration'Max (0.001, Config.Options.Poll_Interval));

                  if Heartbeat_Active
                    and then Ada.Calendar.Clock >= Next_Heartbeat
                  then
                     if Heartbeat_Outstanding then
                        Control.Set_Error
                          ("Gateway heartbeat ACK was not received");
                        Leave_Connection := True;
                     else
                        Send_Heartbeat (Heartbeat_Outstanding);
                        Next_Heartbeat :=
                          Ada.Calendar.Clock + Heartbeat_Interval;
                     end if;
                  end if;

                  if Available and then not Leave_Connection then
                     case Item.Kind is
                        when Discord.Transport.WebSocket.Opened =>
                           null;

                        when Discord.Transport.WebSocket.Text_Message =>
                           declare
                              Payload : constant
                                Discord.Gateway.Payloads.Payload :=
                                  Discord.Gateway.Payloads.Decode
                                    (To_String (Item.Data));
                           begin
                              if Payload.Has_Sequence then
                                 Control.Set_Sequence (Payload.Sequence);
                              end if;

                              case Payload.Op is
                                 when Discord.Gateway.Opcodes.Hello =>
                                    if Discord.JSON.Kind (Payload.Data)
                                         /= Discord.JSON.Object_Kind
                                      or else not Discord.JSON.Has_Field
                                        (Payload.Data, "heartbeat_interval")
                                    then
                                       raise Discord.Errors.Decode_Error with
                                         "Gateway Hello has no "
                                         & "heartbeat_interval";
                                    end if;

                                    Heartbeat_Interval :=
                                      Duration
                                        (Discord.JSON.As_Long_Long_Integer
                                           (Discord.JSON.Field
                                              (Payload.Data,
                                               "heartbeat_interval")))
                                      / 1_000;
                                    if Heartbeat_Interval <= 0.0 then
                                       raise Discord.Errors.Decode_Error with
                                         "Gateway heartbeat interval "
                                         & "is invalid";
                                    end if;

                                    Heartbeat_Active := True;
                                    Next_Heartbeat :=
                                      Ada.Calendar.Clock +
                                      (if Config.Options
                                            .Initial_Heartbeat_Jitter
                                       then Random_Duration
                                         (0.0, Heartbeat_Interval)
                                       else 0.0);

                                    if Control.Has_Resumable_Session then
                                       Socket.Send_Text
                                         (Discord.Gateway.Payloads.Resume
                                            (To_String (Config.Token),
                                             To_String (Control.Session_Id),
                                             Control.Sequence));
                                       Control.Set_State (Resuming);
                                    else
                                       Socket.Send_Text
                                         (Discord.Gateway.Payloads.Identify
                                            (To_String (Config.Token),
                                             Config.Intents,
                                             To_String (Config.OS)));
                                       Control.Set_State (Identifying);
                                    end if;

                                 when Discord.Gateway.Opcodes.Heartbeat_ACK =>
                                    Heartbeat_Outstanding := False;

                                 when Discord.Gateway.Opcodes.Heartbeat =>
                                    Send_Heartbeat (Heartbeat_Outstanding);

                                 when Discord.Gateway.Opcodes.Dispatch =>
                                    declare
                                       Event_Name : constant String :=
                                         To_String (Payload.Event_Name);
                                    begin
                                       if Event_Name = "READY" then
                                          if Discord.JSON.Kind (Payload.Data)
                                               /= Discord.JSON.Object_Kind
                                            or else not Discord.JSON.Has_Field
                                              (Payload.Data, "session_id")
                                            or else not Discord.JSON.Has_Field
                                              (Payload.Data,
                                               "resume_gateway_url")
                                          then
                                             raise Discord.Errors.Decode_Error
                                               with "READY is missing "
                                               & "session data";
                                          end if;
                                          Control.Set_Session
                                            (Discord.JSON.As_String
                                               (Discord.JSON.Field
                                                  (Payload.Data,
                                                   "session_id")),
                                             Discord.JSON.As_String
                                               (Discord.JSON.Field
                                                  (Payload.Data,
                                                   "resume_gateway_url")));
                                          Attempt := 0;
                                          Control.Set_State (Ready);
                                       elsif Event_Name = "RESUMED" then
                                          Attempt := 0;
                                          Control.Set_State (Ready);
                                       end if;

                                       if Config.Event_Sink /= null then
                                          begin
                                             Config.Event_Sink.Submit
                                               ((Name =>
                                                   Payload.Event_Name,
                                                 Data => Payload.Data,
                                                 Has_Sequence =>
                                                   Payload.Has_Sequence,
                                                 Sequence =>
                                                   Payload.Sequence));
                                          exception
                                             when others =>
                                                Control.Set_Error
                                                  ("Dispatch sink rejected "
                                                   & Event_Name);
                                          end;
                                       end if;
                                    end;

                                 when Discord.Gateway.Opcodes.Reconnect =>
                                    Immediate_Reconnect := True;
                                    Leave_Connection := True;

                                 when Discord.Gateway.Opcodes.Invalid_Session
                                 =>
                                    if Discord.JSON.Kind (Payload.Data)
                                         /= Discord.JSON.Boolean_Kind
                                    then
                                       raise Discord.Errors.Decode_Error with
                                         "Invalid Session d must be boolean";
                                    end if;
                                    if not Discord.JSON.As_Boolean
                                      (Payload.Data)
                                    then
                                       Mode := New_Session;
                                    end if;
                                    Interruptible_Delay
                                      (Random_Duration
                                         (Config.Options.Invalid_Session_Min,
                                          Config.Options.Invalid_Session_Max));
                                    Leave_Connection := True;

                                 when others =>
                                    null;
                              end case;
                           end;

                        when Discord.Transport.WebSocket.Closed
                           | Discord.Transport.WebSocket.Failed =>
                           declare
                              Action : constant
                                Discord.Gateway.Close_Codes.Close_Action :=
                                  Discord.Gateway.Close_Codes.Action_For
                                    (Item.Close_Code);
                           begin
                              if Action = Discord.Gateway.Close_Codes.Stop then
                                 Mode := Fatal_Error;
                                 Control.Set_Error
                                   (Discord.Gateway.Close_Codes.Description
                                      (Item.Close_Code));
                              elsif Action = Discord.Gateway.Close_Codes
                                .Reconnect_And_Identify
                              then
                                 Mode := New_Session;
                              end if;
                              Leave_Connection := True;
                           end;
                     end case;
                  end if;
               end;

               exit Connection_Loop when Leave_Connection;
            end loop Connection_Loop;

            if Control.Stop_Requested then
               if Socket.Is_Open then
                  Socket.Close (1_000, "client shutdown");
               end if;
               Finish (Stopped);
               exit Main_Loop;
            elsif Mode = Fatal_Error then
               Finish (Failed);
               exit Main_Loop;
            end if;

            if Mode = New_Session then
               Control.Clear_Session;
            end if;
            if Socket.Is_Open then
               Socket.Close (1_001, "Gateway reconnect");
            end if;

            Control.Note_Reconnect;
            Control.Set_State (Reconnecting);
            if not Immediate_Reconnect then
               Interruptible_Delay (Backoff);
            end if;
            Attempt := Attempt + 1;
         exception
            when Error : others =>
               Control.Set_Error
                 ("Gateway session error: "
                  & Ada.Exceptions.Exception_Name (Error)
                  & (if Ada.Exceptions.Exception_Message (Error)'Length > 0
                     then ": " & Ada.Exceptions.Exception_Message (Error)
                     else ""));
               if Socket.Is_Open then
                  Socket.Close (1_001, "Gateway session error");
               end if;
               Control.Note_Reconnect;
               Control.Set_State (Reconnecting);
               Interruptible_Delay (Backoff);
               Attempt := Attempt + 1;
         end;
      end loop Main_Loop;
   exception
      when Error : others =>
         Finish
           (Failed,
            "Gateway worker stopped unexpectedly: "
            & Ada.Exceptions.Exception_Name (Error));
   end Session_Worker;

   procedure Free is new Ada.Unchecked_Deallocation
     (Session_Worker, Worker_Access);

   procedure Configure
     (This        : in out Object;
      Socket      : not null WebSocket_Access;
      Token       : String;
      Intents     : Discord.Gateway.Intents.Intent_Set;
      Gateway_URL : String := "wss://gateway.discord.gg";
      OS          : String := "unknown";
      Options     : Session_Options := (others => <>);
      Event_Sink  : Discord.Gateway.Event_Sinks.Sink_Access := null)
   is
   begin
      if This.Worker /= null then
         Stop (This);
      end if;
      if Token'Length = 0 then
         raise Discord.Errors.Configuration_Error with
           "Discord bot token must not be empty";
      elsif Gateway_URL'Length = 0 then
         raise Discord.Errors.Configuration_Error with
           "Gateway URL must not be empty";
      elsif Options.Poll_Interval <= 0.0
        or else Options.Reconnect_Min < 0.0
        or else Options.Reconnect_Max < Options.Reconnect_Min
        or else Options.Invalid_Session_Min < 0.0
        or else Options.Invalid_Session_Max < Options.Invalid_Session_Min
      then
         raise Discord.Errors.Configuration_Error with
           "Gateway session timing options are invalid";
      end if;

      This.Socket := Socket;
      This.Config.Token := To_Unbounded_String (Token);
      This.Config.Intents := Intents;
      This.Config.Gateway_URL := To_Unbounded_String (Gateway_URL);
      This.Config.OS := To_Unbounded_String (OS);
      This.Config.Options := Options;
      This.Config.Event_Sink := Event_Sink;
      This.Control.Clear_Session;
      This.Configured := True;
   end Configure;

   procedure Start (This : in out Object) is
   begin
      if not This.Configured or else This.Socket = null then
         raise Discord.Errors.Configuration_Error with
           "Gateway session is not configured";
      elsif This.Worker /= null and then not This.Worker'Terminated then
         raise Discord.Errors.Configuration_Error with
           "Gateway session is already running";
      end if;

      if This.Worker /= null then
         Free (This.Worker);
      end if;
      This.Control.Prepare;
      This.Worker := new Session_Worker
        (Socket  => This.Socket,
         Control => This.Control'Unchecked_Access,
         Config  => This.Config'Unchecked_Access);
   end Start;

   procedure Stop (This : in out Object) is
   begin
      if This.Worker = null then
         This.Control.Set_State (Stopped);
         return;
      end if;

      This.Control.Request_Stop;
      if This.Socket /= null and then This.Socket.Is_Open then
         This.Socket.Close (1_000, "client shutdown");
      end if;
      This.Control.Wait_Stopped;
      Free (This.Worker);
   end Stop;

   procedure Wait_Until_Ready
     (This      : in out Object;
      Timeout   : Duration;
      Succeeded : out Boolean)
   is
   begin
      select
         This.Control.Wait_Ready (Succeeded);
      or
         delay Duration'Max (0.0, Timeout);
         Succeeded := False;
      end select;
   end Wait_Until_Ready;

   function State (This : Object) return Session_State is
     (This.Control.State);
   function Is_Ready (This : Object) return Boolean is
     (This.Control.State = Ready);
   function Has_Sequence (This : Object) return Boolean is
     (This.Control.Has_Sequence);
   function Sequence (This : Object) return Long_Long_Integer is
     (This.Control.Sequence);
   function Session_Id (This : Object) return String is
     (To_String (This.Control.Session_Id));
   function Resume_Gateway_URL (This : Object) return String is
     (To_String (This.Control.Resume_URL));
   function Last_Error (This : Object) return String is
     (To_String (This.Control.Last_Error));
   function Reconnect_Count (This : Object) return Natural is
     (This.Control.Reconnect_Count);

   overriding procedure Finalize (This : in out Object) is
   begin
      Stop (This);
   exception
      when others =>
         if This.Worker /= null and then not This.Worker'Terminated then
            abort This.Worker.all;
         end if;
         Free (This.Worker);
   end Finalize;
end Discord.Gateway.Session;
