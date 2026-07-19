with Ada.Exceptions;
with Ada.Streams;
with Ada.Strings.Fixed;
with Ada.Unchecked_Deallocation;
with AWS.Net;
with AWS.Net.WebSocket.Discord_Ada_Bridge;
with Discord.Errors;
with Discord.Transport.AWS_TLS;

package body Discord.Transport.WebSocket.AWS is
   use Ada.Strings.Unbounded;

   protected body Event_Queue is
      procedure Try_Enqueue
        (Item     : Discord.Transport.WebSocket.Event;
         Accepted : out Boolean)
      is
      begin
         if Count = Queue_Capacity then
            Accepted := False;
            return;
         end if;

         Items (Tail) := Item;
         Tail := (if Tail = Queue_Capacity then 1 else Tail + 1);
         Count := Count + 1;
         Accepted := True;
      end Try_Enqueue;

      entry Dequeue
        (Item : out Discord.Transport.WebSocket.Event)
        when Count > 0
      is
      begin
         Item := Items (Head);
         Head := (if Head = Queue_Capacity then 1 else Head + 1);
         Count := Count - 1;
      end Dequeue;
   end Event_Queue;

   protected body Message_Queue is
      procedure Try_Enqueue
        (Item     : Ada.Strings.Unbounded.Unbounded_String;
         Accepted : out Boolean)
      is
      begin
         if Count = Queue_Capacity then
            Accepted := False;
            return;
         end if;

         Items (Tail) := Item;
         Tail := (if Tail = Queue_Capacity then 1 else Tail + 1);
         Count := Count + 1;
         Accepted := True;
      end Try_Enqueue;

      procedure Try_Dequeue
        (Item      : out Ada.Strings.Unbounded.Unbounded_String;
         Available : out Boolean)
      is
      begin
         if Count = 0 then
            Item := Null_Unbounded_String;
            Available := False;
            return;
         end if;

         Item := Items (Head);
         Head := (if Head = Queue_Capacity then 1 else Head + 1);
         Count := Count - 1;
         Available := True;
      end Try_Dequeue;
   end Message_Queue;

   protected body Connection_State is
      procedure Set_Open is
      begin
         Open_Flag := True;
         Close_Requested := False;
      end Set_Open;

      procedure Set_Closed is
      begin
         Open_Flag := False;
      end Set_Closed;

      procedure Request_Close (Code : Natural; Reason : String) is
      begin
         Close_Requested := True;
         Requested_Code := Code;
         Requested_Reason := To_Unbounded_String (Reason);
      end Request_Close;

      procedure Close_Request
        (Requested : out Boolean;
         Code      : out Natural;
         Reason    : out Ada.Strings.Unbounded.Unbounded_String)
      is
      begin
         Requested := Close_Requested;
         Code := Requested_Code;
         Reason := Requested_Reason;
      end Close_Request;

      function Is_Open return Boolean is
        (Open_Flag);

      entry Wait_Closed when not Open_Flag is
      begin
         null;
      end Wait_Closed;
   end Connection_State;

   function Close_Code
     (Error : Standard.AWS.Net.WebSocket.Error_Type)
      return Natural
   is
   begin
      case Error is
         when Standard.AWS.Net.WebSocket.Normal_Closure =>
            return 1_000;
         when Standard.AWS.Net.WebSocket.Going_Away =>
            return 1_001;
         when Standard.AWS.Net.WebSocket.Protocol_Error =>
            return 1_002;
         when Standard.AWS.Net.WebSocket.Unsupported_Data =>
            return 1_003;
         when Standard.AWS.Net.WebSocket.No_Status_Received =>
            return 1_005;
         when Standard.AWS.Net.WebSocket.Abnormal_Closure =>
            return 1_006;
         when Standard.AWS.Net.WebSocket.Invalid_Frame_Payload_Data =>
            return 1_007;
         when Standard.AWS.Net.WebSocket.Policy_Violation =>
            return 1_008;
         when Standard.AWS.Net.WebSocket.Message_Too_Big =>
            return 1_009;
         when Standard.AWS.Net.WebSocket.Mandatory_Extension =>
            return 1_010;
         when Standard.AWS.Net.WebSocket.Internal_Server_Error =>
            return 1_011;
         when Standard.AWS.Net.WebSocket.TLS_Handshake =>
            return 1_015;
         when Standard.AWS.Net.WebSocket.Cannot_Resolve_Error =>
            return 1_006;
         when others =>
            return 4_000;
      end case;
   end Close_Code;

   function AWS_Error
     (Code : Natural)
      return Standard.AWS.Net.WebSocket.Error_Type
   is
   begin
      case Code is
         when 1_001 =>
            return Standard.AWS.Net.WebSocket.Going_Away;
         when 1_002 =>
            return Standard.AWS.Net.WebSocket.Protocol_Error;
         when 1_003 =>
            return Standard.AWS.Net.WebSocket.Unsupported_Data;
         when 1_007 =>
            return Standard.AWS.Net.WebSocket.Invalid_Frame_Payload_Data;
         when 1_008 =>
            return Standard.AWS.Net.WebSocket.Policy_Violation;
         when 1_009 =>
            return Standard.AWS.Net.WebSocket.Message_Too_Big;
         when 1_011 =>
            return Standard.AWS.Net.WebSocket.Internal_Server_Error;
         when others =>
            return Standard.AWS.Net.WebSocket.Normal_Closure;
      end case;
   end AWS_Error;

   overriding procedure On_Message
     (Socket  : in out Client_Socket;
      Message : Ada.Strings.Unbounded.Unbounded_String)
   is
      Accepted : Boolean;
   begin
      if Length (Message)
        > Discord.Transport.WebSocket.Maximum_Gateway_Payload_Size
      then
         Socket.Events.Try_Enqueue
           ((Kind       => Discord.Transport.WebSocket.Failed,
             Data       =>
               To_Unbounded_String
                 ("incoming Gateway payload exceeds 4096 bytes"),
             Close_Code => 1_009),
            Accepted);
         Socket.State.Request_Close
           (1_009, "Gateway payload exceeds 4096 bytes");
         return;
      end if;

      Socket.Events.Try_Enqueue
        ((Kind       => Discord.Transport.WebSocket.Text_Message,
          Data       => Message,
          Close_Code => 0),
         Accepted);

      if not Accepted then
         Socket.State.Request_Close
           (1_008, "incoming WebSocket queue overflow");
      end if;
   end On_Message;

   overriding procedure On_Open
     (Socket  : in out Client_Socket;
      Message : String)
   is
      Accepted : Boolean;
   begin
      Socket.State.Set_Open;
      Socket.Events.Try_Enqueue
        ((Kind       => Discord.Transport.WebSocket.Opened,
          Data       => To_Unbounded_String (Message),
          Close_Code => 0),
         Accepted);
   end On_Open;

   overriding procedure On_Close
     (Socket  : in out Client_Socket;
      Message : String)
   is
      Accepted : Boolean;
      Code : constant Natural :=
        Close_Code
          (Standard.AWS.Net.WebSocket.Error
             (Standard.AWS.Net.WebSocket.Object (Socket)));
   begin
      Socket.State.Set_Closed;
      Socket.Events.Try_Enqueue
        ((Kind       => Discord.Transport.WebSocket.Closed,
          Data       => To_Unbounded_String (Message),
          Close_Code => Code),
         Accepted);
   end On_Close;

   overriding procedure On_Error
     (Socket  : in out Client_Socket;
      Message : String)
   is
      Accepted : Boolean;
      Code : constant Natural :=
        Close_Code
          (Standard.AWS.Net.WebSocket.Error
             (Standard.AWS.Net.WebSocket.Object (Socket)));
   begin
      Socket.State.Set_Closed;
      Socket.Events.Try_Enqueue
        ((Kind       => Discord.Transport.WebSocket.Failed,
          Data       => To_Unbounded_String (Message),
          Close_Code => Code),
         Accepted);
   end On_Error;

   procedure Receive_Pending (Socket : in out Client_Socket) is
      use type Ada.Streams.Stream_Element_Offset;
      use type Standard.AWS.Net.WebSocket.Kind_Type;

      Data : Ada.Streams.Stream_Element_Array (1 .. 4_096);
      Last : Ada.Streams.Stream_Element_Offset;
      Message : Unbounded_String;

      function To_String
        (Item : Ada.Streams.Stream_Element_Array)
         return String
      is
         Result : String (1 .. Item'Length);
         Cursor : Positive := Result'First;
      begin
         for Element of Item loop
            Result (Cursor) :=
              Standard.Character'Val (Natural (Element));
            Cursor := Cursor + 1;
         end loop;
         return Result;
      end To_String;
   begin
      loop
         Standard.AWS.Net.Receive
           (Standard.AWS.Net.Socket_Type'Class (Socket),
            Data,
            Last);

         case Standard.AWS.Net.WebSocket.Kind
           (Standard.AWS.Net.WebSocket.Object (Socket))
         is
            when Standard.AWS.Net.WebSocket.Text =>
               if Last >= Data'First then
                  Append
                    (Message,
                     To_String (Data (Data'First .. Last)));
               end if;

               if Standard.AWS.Net.WebSocket.End_Of_Message
                    (Standard.AWS.Net.WebSocket.Object (Socket))
               then
                  On_Message (Socket, Message);
                  exit;
               end if;

            when Standard.AWS.Net.WebSocket.Binary =>
               Socket.State.Request_Close
                 (1_003, "binary Gateway payload is unsupported");
               exit;

            when Standard.AWS.Net.WebSocket.Connection_Close =>
               On_Close (Socket, To_String (Message));
               exit;

            when Standard.AWS.Net.WebSocket.Ping
               | Standard.AWS.Net.WebSocket.Pong
               | Standard.AWS.Net.WebSocket.Connection_Open =>
               exit;

            when Standard.AWS.Net.WebSocket.Unknown =>
               On_Error (Socket, "unknown WebSocket frame type");
               exit;
         end case;
      end loop;
   end Receive_Pending;

   procedure Deliver_Buffered_Frames
     (Socket : in out Client_Socket;
      Raw    : Unbounded_String)
   is
      Data : constant String := To_String (Raw);
      Position : Natural := Data'First;

      function Byte_At (Index : Positive) return Natural is
        (Standard.Character'Pos (Data (Index)));
   begin
      while Position <= Data'Last loop
         if Position + 1 > Data'Last then
            raise Discord.Errors.WebSocket_Error with
              "incomplete WebSocket frame after HTTP upgrade";
         end if;

         declare
            First_Byte  : constant Natural := Byte_At (Position);
            Second_Byte : constant Natural := Byte_At (Position + 1);
            Opcode      : constant Natural := First_Byte mod 16;
            Masked      : constant Boolean := Second_Byte >= 128;
            Length_Code : constant Natural := Second_Byte mod 128;
            Cursor      : Natural := Position + 2;
            Payload_Length : Natural := Length_Code;
         begin
            if First_Byte / 64 /= 2 then
               raise Discord.Errors.WebSocket_Error with
                 "fragmented or reserved Gateway frame is unsupported";
            elsif Masked then
               raise Discord.Errors.WebSocket_Error with
                 "Gateway server sent an invalid masked frame";
            end if;

            if Length_Code = 126 then
               if Cursor + 1 > Data'Last then
                  raise Discord.Errors.WebSocket_Error with
                    "incomplete extended WebSocket frame length";
               end if;

               Payload_Length :=
                 Byte_At (Cursor) * 256 + Byte_At (Cursor + 1);
               Cursor := Cursor + 2;
            elsif Length_Code = 127 then
               if Cursor + 7 > Data'Last then
                  raise Discord.Errors.WebSocket_Error with
                    "incomplete extended WebSocket frame length";
               end if;

               Payload_Length := 0;
               for Index in Cursor .. Cursor + 7 loop
                  if Payload_Length > (Natural'Last - Byte_At (Index)) / 256
                  then
                     raise Discord.Errors.WebSocket_Error with
                       "WebSocket frame length exceeds this platform";
                  end if;
                  Payload_Length :=
                    Payload_Length * 256 + Byte_At (Index);
               end loop;
               Cursor := Cursor + 8;
            end if;

            if Payload_Length
              > Discord.Transport.WebSocket.Maximum_Gateway_Payload_Size
            then
               raise Discord.Errors.WebSocket_Error with
                 "incoming Gateway payload exceeds 4096 bytes";
            elsif Payload_Length > 0
              and then Cursor + Payload_Length - 1 > Data'Last
            then
               raise Discord.Errors.WebSocket_Error with
                 "incomplete WebSocket payload after HTTP upgrade";
            end if;

            declare
               Payload : constant String :=
                 (if Payload_Length = 0
                  then ""
                  else Data (Cursor .. Cursor + Payload_Length - 1));
            begin
               case Opcode is
                  when 1 =>
                     On_Message
                       (Socket, To_Unbounded_String (Payload));
                  when 2 =>
                     Socket.State.Request_Close
                       (1_003, "binary Gateway payload is unsupported");
                  when 8 =>
                     On_Close (Socket, Payload);
                  when 9 | 10 =>
                     null;
                  when others =>
                     Socket.State.Request_Close
                       (1_002, "unknown WebSocket opcode");
               end case;
            end;

            Position := Cursor + Payload_Length;
         end;
      end loop;
   end Deliver_Buffered_Frames;

   task body Poller is
      use type Ada.Streams.Stream_Element_Offset;

      Requested : Boolean;
      Code      : Natural;
      Reason    : Unbounded_String;
      Message   : Unbounded_String;
      Available : Boolean;
      Accepted  : Boolean;
   begin
      loop
         State.Close_Request (Requested, Code, Reason);
         if Requested then
            Standard.AWS.Net.WebSocket.Close
              (Standard.AWS.Net.WebSocket.Object (Socket.all),
               To_String (Reason),
               AWS_Error (Code));
            State.Set_Closed;
            exit;
         end if;

         Outgoing.Try_Dequeue (Message, Available);
         if Available then
            Standard.AWS.Net.WebSocket.Send
              (Standard.AWS.Net.WebSocket.Object (Socket.all),
               Message,
               Is_Binary => False);
         end if;

         if Standard.AWS.Net.Pending
              (Standard.AWS.Net.Socket_Type'Class (Socket.all)) > 0
         then
            Receive_Pending (Socket.all);
         elsif Standard.AWS.Net.WebSocket.Poll
                 (Socket.all, Timeout => 0.05)
         then
            null;
         end if;

         exit when not State.Is_Open;
      end loop;
   exception
      when Error : others =>
         State.Set_Closed;
         Events.Try_Enqueue
           ((Kind       => Discord.Transport.WebSocket.Failed,
             Data       =>
               To_Unbounded_String
                 ("AWS WebSocket poll failed: "
                  & Ada.Exceptions.Exception_Name (Error)),
             Close_Code => 1_006),
            Accepted);
   end Poller;

   procedure Free is new Ada.Unchecked_Deallocation
     (Client_Socket, Client_Socket_Access);
   procedure Free is new Ada.Unchecked_Deallocation
     (Event_Queue, Event_Queue_Access);
   procedure Free is new Ada.Unchecked_Deallocation
     (Message_Queue, Message_Queue_Access);
   procedure Free is new Ada.Unchecked_Deallocation
     (Connection_State, Connection_State_Access);
   procedure Free is new Ada.Unchecked_Deallocation
     (Poller, Poller_Access);

   procedure Release (This : in out Transport) is
   begin
      begin
         if This.State /= null and then This.State.Is_Open then
            This.State.Request_Close (1_000, "transport shutdown");
            This.State.Wait_Closed;
         end if;

         if This.Worker /= null and then not This.Worker'Terminated then
            abort This.Worker.all;
         end if;
      exception
         when others =>
            null;
      end;

      begin
         Free (This.Worker);
      exception
         when others =>
            This.Worker := null;
      end;

      begin
         Free (This.Socket);
      exception
         when others =>
            This.Socket := null;
      end;

      begin
         Free (This.Events);
      exception
         when others =>
            This.Events := null;
      end;

      begin
         Free (This.Outgoing);
      exception
         when others =>
            This.Outgoing := null;
      end;

      begin
         Free (This.State);
      exception
         when others =>
            This.State := null;
      end;
   end Release;

   function Normalized_URI (URI : String) return String is
      Query : constant Natural := Ada.Strings.Fixed.Index (URI, "?");
   begin
      if Query = 0
        and then
          (URI = "wss://gateway.discord.gg"
           or else URI = "wss://gateway.discord.gg/")
      then
         return Default_Gateway_URI;
      end if;

      return URI;
   end Normalized_URI;

   overriding procedure Connect
     (This : in out Transport;
      URI  : String)
   is
      Target : constant String := Normalized_URI (URI);
   begin
      Discord.Transport.AWS_TLS.Ensure;

      if Target'Length < 6
        or else Target (Target'First .. Target'First + 5) /= "wss://"
      then
         raise Discord.Errors.WebSocket_Error with
           "Discord Gateway transport requires a wss:// URI";
      end if;

      Release (This);

      This.Events := new Event_Queue;
      This.Outgoing := new Message_Queue;
      This.State := new Connection_State;
      This.Socket :=
        new Client_Socket'
          (Standard.AWS.Net.WebSocket.Object with
             Events => This.Events,
             State  => This.State);

      Standard.AWS.Net.WebSocket.Connect (This.Socket.all, Target);

      declare
         Buffered : constant Unbounded_String :=
           Standard.AWS.Net.WebSocket.Discord_Ada_Bridge.Take_Buffered_Input
             (This.Socket.all);
      begin
         if Length (Buffered) > 0 then
            Deliver_Buffered_Frames (This.Socket.all, Buffered);
         end if;
      end;

      This.Worker :=
        new Poller
          (Socket   => This.Socket,
           Events   => This.Events,
           Outgoing => This.Outgoing,
           State    => This.State);
   exception
      when Discord.Errors.WebSocket_Error =>
         Release (This);
         raise;
      when Error : others =>
         Release (This);
         raise Discord.Errors.WebSocket_Error with
           "AWS WebSocket connect failed: "
           & Ada.Exceptions.Exception_Name (Error)
           & ": "
           & Ada.Exceptions.Exception_Message (Error);
   end Connect;

   overriding procedure Send_Text
     (This    : in out Transport;
      Message : String)
   is
      Accepted : Boolean;
   begin
      if This.State = null or else not This.State.Is_Open then
         raise Discord.Errors.WebSocket_Error with
           "WebSocket is not connected";
      elsif Message'Length
        > Discord.Transport.WebSocket.Maximum_Gateway_Payload_Size
      then
         raise Discord.Errors.WebSocket_Error with
           "WebSocket payload exceeds 4096 bytes";
      end if;

      This.Outgoing.Try_Enqueue
        (To_Unbounded_String (Message), Accepted);
      if not Accepted then
         raise Discord.Errors.Queue_Overflow_Error with
           "outgoing WebSocket queue is full";
      end if;
   end Send_Text;

   overriding procedure Poll
     (This      : in out Transport;
      Item      : out Discord.Transport.WebSocket.Event;
      Available : out Boolean;
      Timeout   : Duration)
   is
   begin
      if This.Events = null then
         Item := (others => <>);
         Available := False;
         return;
      end if;

      select
         This.Events.Dequeue (Item);
         Available := True;
      or
         delay Duration'Max (0.0, Timeout);
         Item := (others => <>);
         Available := False;
      end select;
   end Poll;

   overriding procedure Close
     (This   : in out Transport;
      Code   : Natural := 1_000;
      Reason : String := "")
   is
   begin
      if This.State /= null and then This.State.Is_Open then
         This.State.Request_Close (Code, Reason);
      end if;
   end Close;

   overriding function Is_Open (This : Transport) return Boolean is
     (This.State /= null and then This.State.Is_Open);

   overriding procedure Finalize (This : in out Transport) is
   begin
      Release (This);
   end Finalize;
end Discord.Transport.WebSocket.AWS;
