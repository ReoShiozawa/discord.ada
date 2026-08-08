with Ada.Exceptions;
with Ada.Unchecked_Deallocation;
with Discord.JSON.Decode;

package body Discord.Gateway.Dispatch is
   use Ada.Strings.Unbounded;

   protected body Work_Queue is
      procedure Reset is
      begin
         Head := 1;
         Tail := 1;
         Count := 0;
         Active := 0;
         Processed := 0;
         Dropped := 0;
         Handler_Errors := 0;
      end Reset;

      procedure Try_Submit
        (Item     : Discord.Gateway.Event_Sinks.Event;
         Accepted : out Boolean)
      is
      begin
         if Count = Queue_Capacity then
            Dropped := Dropped + 1;
            Accepted := False;
            return;
         end if;
         Items (Tail) := (Shutdown => False, Event => Item);
         Tail := (if Tail = Queue_Capacity then 1 else Tail + 1);
         Count := Count + 1;
         Accepted := True;
      end Try_Submit;

      procedure Note_Dropped is
      begin
         Dropped := Dropped + 1;
      end Note_Dropped;

      entry Submit_Shutdown when Count < Queue_Capacity is
      begin
         Items (Tail) := (Shutdown => True, Event => <>);
         Tail := (if Tail = Queue_Capacity then 1 else Tail + 1);
         Count := Count + 1;
      end Submit_Shutdown;

      entry Dequeue (Item : out Work_Item) when Count > 0 is
      begin
         Item := Items (Head);
         Head := (if Head = Queue_Capacity then 1 else Head + 1);
         Count := Count - 1;
         if not Item.Shutdown then
            Active := Active + 1;
         end if;
      end Dequeue;

      procedure Complete is
      begin
         Active := Active - 1;
         Processed := Processed + 1;
      end Complete;

      procedure Note_Handler_Error is
      begin
         Handler_Errors := Handler_Errors + 1;
      end Note_Handler_Error;

      entry Wait_Idle when Count = 0 and then Active = 0 is
      begin
         null;
      end Wait_Idle;

      function Processed_Count return Natural is (Processed);
      function Dropped_Count return Natural is (Dropped);
      function Handler_Error_Count return Natural is (Handler_Errors);
   end Work_Queue;

   protected body Handler_Registry is
      procedure Set_Message (Handler : Message_Handler) is
      begin
         Message_Value := Handler;
      end Set_Message;

      procedure Set_Guild (Handler : Guild_Handler) is
      begin
         Guild_Value := Handler;
      end Set_Guild;

      procedure Set_Channel (Handler : Channel_Handler) is
      begin
         Channel_Value := Handler;
      end Set_Channel;

      procedure Set_Interaction (Handler : Interaction_Handler) is
      begin
         Interaction_Value := Handler;
      end Set_Interaction;

      procedure Set_Ready (Handler : Ready_Handler) is
      begin
         Ready_Value := Handler;
      end Set_Ready;

      procedure Set_Resumed (Handler : Resumed_Handler) is
      begin
         Resumed_Value := Handler;
      end Set_Resumed;

      procedure Set_Raw (Handler : Raw_Handler) is
      begin
         Raw_Value := Handler;
      end Set_Raw;

      procedure Set_Error (Handler : Error_Handler) is
      begin
         Error_Value := Handler;
      end Set_Error;

      function Message return Message_Handler is (Message_Value);
      function Guild return Guild_Handler is (Guild_Value);
      function Channel return Channel_Handler is (Channel_Value);
      function Interaction return Interaction_Handler is
        (Interaction_Value);
      function Ready return Ready_Handler is (Ready_Value);
      function Resumed return Resumed_Handler is (Resumed_Value);
      function Raw return Raw_Handler is (Raw_Value);
      function Error return Error_Handler is (Error_Value);
   end Handler_Registry;

   task body Worker_Task is
      procedure Report_Error
        (Event_Name : String;
         Error      : Ada.Exceptions.Exception_Occurrence)
      is
         Handler : constant Error_Handler := Handlers.Error;
      begin
         Queue.Note_Handler_Error;
         if Handler /= null then
            begin
               Handler.all
                 (Event_Name,
                  Ada.Exceptions.Exception_Name (Error)
                  & (if Ada.Exceptions.Exception_Message (Error)'Length > 0
                     then ": " & Ada.Exceptions.Exception_Message (Error)
                     else ""));
            exception
               when others =>
                  null;
            end;
         end if;
      end Report_Error;

      procedure Invoke_Typed
        (Event_Name : String;
         Data       : Discord.JSON.Value)
      is
      begin
         if Event_Name = "MESSAGE_CREATE"
         then
            declare
               Item : constant Discord.Models.Messages.Message :=
                 Discord.Models.Messages.Decode (Data);
            begin
               Discord.Cache.Store (Cache.all, Item.Author);
               if Handlers.Message /= null then
                  Handlers.Message.all (Event_Name, Item);
               end if;
            end;
         elsif Event_Name in "GUILD_CREATE" | "GUILD_UPDATE" | "GUILD_DELETE"
         then
            declare
               Item : constant Discord.Models.Guilds.Guild :=
                 Discord.Models.Guilds.Decode (Data);
            begin
               if Event_Name = "GUILD_DELETE" then
                  Discord.Cache.Remove_Guild (Cache.all, Item.Id);
               else
                  Discord.Cache.Store (Cache.all, Item);
               end if;
               if Handlers.Guild /= null then
                  Handlers.Guild.all (Event_Name, Item);
               end if;
            end;
         elsif Event_Name in
           "CHANNEL_CREATE" | "CHANNEL_UPDATE" | "CHANNEL_DELETE"
         then
            declare
               Item : constant Discord.Models.Channels.Channel :=
                 Discord.Models.Channels.Decode (Data);
            begin
               if Event_Name = "CHANNEL_DELETE" then
                  Discord.Cache.Remove_Channel (Cache.all, Item.Id);
               else
                  Discord.Cache.Store (Cache.all, Item);
               end if;
               if Handlers.Channel /= null then
                  Handlers.Channel.all (Event_Name, Item);
               end if;
            end;
         elsif Event_Name = "INTERACTION_CREATE"
           and then Handlers.Interaction /= null
         then
            Handlers.Interaction.all
              (Discord.Models.Interactions.Decode (Data));
         elsif Event_Name = "READY" and then Handlers.Ready /= null then
            Handlers.Ready.all
              ((Session_Id =>
                  To_Unbounded_String
                    (Discord.JSON.Decode.Required_String
                       (Data, "session_id", "$.d")),
                Resume_Gateway_URL =>
                  To_Unbounded_String
                    (Discord.JSON.Decode.Required_String
                       (Data, "resume_gateway_url", "$.d")),
                Raw_Data => Data));
         elsif Event_Name = "RESUMED"
           and then Handlers.Resumed /= null
         then
            Handlers.Resumed.all;
         end if;
      end Invoke_Typed;

      Item       : Work_Item;
      Event_Name : Unbounded_String;
   begin
      loop
         Queue.Dequeue (Item);
         exit when Item.Shutdown;
         Event_Name := Item.Event.Name;

         begin
            Invoke_Typed (To_String (Event_Name), Item.Event.Data);
         exception
            when Error : others =>
               Report_Error (To_String (Event_Name), Error);
         end;

         if Handlers.Raw /= null then
            begin
               Handlers.Raw.all
                 (To_String (Event_Name),
                  Item.Event.Data,
                  Item.Event.Has_Sequence,
                  Item.Event.Sequence);
            exception
               when Error : others =>
                  Report_Error (To_String (Event_Name), Error);
            end;
         end if;

         Queue.Complete;
      end loop;
   exception
      when Error : others =>
         Report_Error (To_String (Event_Name), Error);
   end Worker_Task;

   procedure Free is new Ada.Unchecked_Deallocation
     (Worker_Task, Worker_Access);

   procedure Configure
     (This         : in out Object;
      Worker_Count : Positive := 2;
      Cache_Options : Discord.Cache.Options := (others => <>))
   is
   begin
      if This.Started then
         Stop (This);
      end if;
      if Worker_Count > Maximum_Workers then
         raise Constraint_Error with "too many Dispatch workers";
      end if;
      This.Worker_Count := Worker_Count;
      Discord.Cache.Configure (This.Cache, Cache_Options);
   end Configure;

   procedure Start (This : in out Object) is
   begin
      if This.Started then
         return;
      end if;
      This.Queue.Reset;
      for Index in 1 .. This.Worker_Count loop
         This.Workers (Index) := new Worker_Task
           (Queue    => This.Queue'Unchecked_Access,
            Handlers => This.Handlers'Unchecked_Access,
            Cache    => This.Cache'Unchecked_Access);
      end loop;
      This.Started := True;
   end Start;

   procedure Stop (This : in out Object) is
   begin
      if not This.Started then
         return;
      end if;
      for Index in 1 .. This.Worker_Count loop
         This.Queue.Submit_Shutdown;
      end loop;
      for Index in 1 .. This.Worker_Count loop
         Free (This.Workers (Index));
      end loop;
      This.Started := False;
   end Stop;

   procedure On_Message
     (This    : in out Object;
      Handler : Message_Handler)
   is
   begin
      This.Handlers.Set_Message (Handler);
   end On_Message;

   procedure On_Guild
     (This    : in out Object;
      Handler : Guild_Handler)
   is
   begin
      This.Handlers.Set_Guild (Handler);
   end On_Guild;

   procedure On_Channel
     (This    : in out Object;
      Handler : Channel_Handler)
   is
   begin
      This.Handlers.Set_Channel (Handler);
   end On_Channel;

   procedure On_Interaction
     (This    : in out Object;
      Handler : Interaction_Handler)
   is
   begin
      This.Handlers.Set_Interaction (Handler);
   end On_Interaction;

   procedure On_Ready
     (This    : in out Object;
      Handler : Ready_Handler)
   is
   begin
      This.Handlers.Set_Ready (Handler);
   end On_Ready;

   procedure On_Resumed
     (This    : in out Object;
      Handler : Resumed_Handler)
   is
   begin
      This.Handlers.Set_Resumed (Handler);
   end On_Resumed;

   procedure On_Raw
     (This    : in out Object;
      Handler : Raw_Handler)
   is
   begin
      This.Handlers.Set_Raw (Handler);
   end On_Raw;

   procedure On_Error
     (This    : in out Object;
      Handler : Error_Handler)
   is
   begin
      This.Handlers.Set_Error (Handler);
   end On_Error;

   overriding procedure Submit
     (This : in out Object;
      Item : Discord.Gateway.Event_Sinks.Event)
   is
      Accepted : Boolean;
   begin
      if not This.Started then
         This.Queue.Note_Dropped;
         return;
      end if;
      This.Queue.Try_Submit (Item, Accepted);
   end Submit;

   procedure Wait_Until_Idle
     (This    : in out Object;
      Timeout : Duration;
      Idle    : out Boolean)
   is
   begin
      select
         This.Queue.Wait_Idle;
         Idle := True;
      or
         delay Duration'Max (0.0, Timeout);
         Idle := False;
      end select;
   end Wait_Until_Idle;

   function Processed_Count (This : Object) return Natural is
     (This.Queue.Processed_Count);
   function Dropped_Count (This : Object) return Natural is
     (This.Queue.Dropped_Count);
   function Handler_Error_Count (This : Object) return Natural is
     (This.Queue.Handler_Error_Count);

   function Resource_Cache
     (This : aliased in out Object)
      return Cache_Access
   is
     (Cache_Access'(This.Cache'Unchecked_Access));

   overriding procedure Finalize (This : in out Object) is
   begin
      Stop (This);
   exception
      when others =>
         for Index in This.Workers'Range loop
            if This.Workers (Index) /= null
              and then not This.Workers (Index)'Terminated
            then
               abort This.Workers (Index).all;
            end if;
            Free (This.Workers (Index));
         end loop;
   end Finalize;
end Discord.Gateway.Dispatch;
