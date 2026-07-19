with Ada.Characters.Handling;
with Discord.JSON;

package body Discord.Rate_Limits is
   protected body Request_Gate is
      entry Acquire when not Busy is
      begin
         Busy := True;
      end Acquire;

      procedure Release is
      begin
         Busy := False;
      end Release;
   end Request_Gate;

   function Parse_Duration
     (Value   : String;
      Default : Duration := 0.0)
      return Duration
   is
   begin
      if Value'Length = 0 then
         return Default;
      end if;

      return Duration'Max (0.0, Duration'Value (Value));
   exception
      when Constraint_Error =>
         return Default;
   end Parse_Duration;

   function Delay_Until
     (Moment : Ada.Real_Time.Time)
      return Duration
   is
      use type Ada.Real_Time.Time;
   begin
      if Moment <= Ada.Real_Time.Clock then
         return 0.0;
      end if;

      return
        Ada.Real_Time.To_Duration (Moment - Ada.Real_Time.Clock);
   end Delay_Until;

   function Delay_Before
     (This      : Registry;
      Route_Key : String)
      return Duration
   is
      use Ada.Strings.Unbounded;
      Result : Duration := Delay_Until (This.Global_Available);
   begin
      for Item of This.Buckets loop
         if To_String (Item.Route_Key) = Route_Key
           and then Item.Remaining = 0
         then
            Result := Duration'Max (Result, Delay_Until (Item.Available_At));
         end if;
      end loop;

      return Result;
   end Delay_Before;

   procedure Observe
     (This      : in out Registry;
      Route_Key : String;
      Response  : Discord.Transport.HTTP.Response)
   is
      use Ada.Strings.Unbounded;
      use type Ada.Real_Time.Time;

      Bucket : constant String :=
        Discord.Transport.HTTP.Get_Header
          (Response.Headers, "X-RateLimit-Bucket");
      Remaining_Text : constant String :=
        Discord.Transport.HTTP.Get_Header
          (Response.Headers, "X-RateLimit-Remaining");
      Reset_After : constant Duration :=
        Parse_Duration
          (Discord.Transport.HTTP.Get_Header
             (Response.Headers, "X-RateLimit-Reset-After"));
      Remaining : Natural := Natural'Last;
      Index     : Natural := 0;
   begin
      if Remaining_Text'Length > 0 then
         begin
            Remaining := Natural'Value (Remaining_Text);
         exception
            when Constraint_Error =>
               Remaining := Natural'Last;
         end;
      end if;

      for Position in This.Buckets.First_Index .. This.Buckets.Last_Index loop
         if To_String (This.Buckets (Position).Route_Key) = Route_Key then
            Index := Position;
            exit;
         end if;
      end loop;

      declare
         State : constant Bucket_State :=
           (Route_Key    => To_Unbounded_String (Route_Key),
            Bucket_Id    => To_Unbounded_String (Bucket),
            Remaining    => Remaining,
            Available_At =>
              (if Remaining = 0
               then Ada.Real_Time.Clock
                 + Ada.Real_Time.To_Time_Span (Reset_After)
               else Ada.Real_Time.Time_First));
      begin
         if Index = 0 then
            This.Buckets.Append (State);
         else
            This.Buckets.Replace_Element (Positive (Index), State);
         end if;
      end;

      if Response.Status = 429 and then Is_Global (Response) then
         This.Global_Available :=
           Ada.Real_Time.Clock
           + Ada.Real_Time.To_Time_Span (Retry_After (Response));
      end if;
   end Observe;

   function Retry_After
     (Response : Discord.Transport.HTTP.Response)
      return Duration
   is
      use Ada.Strings.Unbounded;
      use type Discord.JSON.Value_Kind;
      Header : constant String :=
        Discord.Transport.HTTP.Get_Header
          (Response.Headers, "Retry-After");
   begin
      if Header'Length > 0 then
         return Parse_Duration (Header);
      end if;

      if Length (Response.Content) > 0 then
         declare
            Data : constant Discord.JSON.Value :=
              Discord.JSON.Parse (To_String (Response.Content));
         begin
            if Discord.JSON.Kind (Data) = Discord.JSON.Object_Kind
              and then Discord.JSON.Has_Field (Data, "retry_after")
            then
               return Duration
                 (Discord.JSON.As_Long_Float
                    (Discord.JSON.Field (Data, "retry_after")));
            end if;
         exception
            when others =>
               null;
         end;
      end if;

      return 1.0;
   end Retry_After;

   function Is_Global
     (Response : Discord.Transport.HTTP.Response)
      return Boolean
   is
      use Ada.Strings.Unbounded;
      use type Discord.JSON.Value_Kind;
      Header : constant String :=
        Ada.Characters.Handling.To_Lower
          (Discord.Transport.HTTP.Get_Header
             (Response.Headers, "X-RateLimit-Global"));
   begin
      if Header = "true" then
         return True;
      end if;

      if Length (Response.Content) > 0 then
         declare
            Data : constant Discord.JSON.Value :=
              Discord.JSON.Parse (To_String (Response.Content));
         begin
            return
              Discord.JSON.Kind (Data) = Discord.JSON.Object_Kind
              and then Discord.JSON.Has_Field (Data, "global")
              and then Discord.JSON.Kind
                (Discord.JSON.Field (Data, "global"))
                  = Discord.JSON.Boolean_Kind
              and then Discord.JSON.As_Boolean
                (Discord.JSON.Field (Data, "global"));
         exception
            when others =>
               return False;
         end;
      end if;

      return False;
   end Is_Global;
end Discord.Rate_Limits;
