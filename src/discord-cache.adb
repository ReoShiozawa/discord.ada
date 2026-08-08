package body Discord.Cache is
   use type Discord.Types.Snowflakes.Snowflake;

   procedure Check (Settings : Options) is
   begin
      if Settings.User_Capacity > Maximum_Entries
        or else Settings.Guild_Capacity > Maximum_Entries
        or else Settings.Channel_Capacity > Maximum_Entries
      then
         raise Constraint_Error with
           "cache capacity exceeds Discord.Cache.Maximum_Entries";
      end if;
   end Check;

   protected body Store_Data is
      procedure Advance is
      begin
         if Clock = Natural'Last then
            Clock := 1;
            for Slot of Users loop
               Slot.Age := 0;
            end loop;
            for Slot of Guilds loop
               Slot.Age := 0;
            end loop;
            for Slot of Channels loop
               Slot.Age := 0;
            end loop;
         else
            Clock := Clock + 1;
         end if;
      end Advance;

      procedure Configure (Settings : Options) is
      begin
         Check (Settings);
         User_Limit := Settings.User_Capacity;
         Guild_Limit := Settings.Guild_Capacity;
         Channel_Limit := Settings.Channel_Capacity;
         Clear;
      end Configure;

      procedure Clear is
      begin
         for Slot of Users loop
            Slot.Occupied := False;
            Slot.Age := 0;
         end loop;
         for Slot of Guilds loop
            Slot.Occupied := False;
            Slot.Age := 0;
         end loop;
         for Slot of Channels loop
            Slot.Occupied := False;
            Slot.Age := 0;
         end loop;
         Clock := 0;
      end Clear;

      procedure Store_User (Item : Discord.Models.Users.User) is
         Target : Positive := 1;
      begin
         Advance;
         for Index in 1 .. User_Limit loop
            if Users (Index).Occupied
              and then Users (Index).Item.Id = Item.Id
            then
               Users (Index).Item := Item;
               Users (Index).Age := Clock;
               return;
            elsif not Users (Index).Occupied then
               Target := Index;
               exit;
            elsif Users (Index).Age < Users (Target).Age then
               Target := Index;
            end if;
         end loop;
         Users (Target) := (Occupied => True, Age => Clock, Item => Item);
      end Store_User;

      procedure Store_Guild (Item : Discord.Models.Guilds.Guild) is
         Target : Positive := 1;
      begin
         Advance;
         for Index in 1 .. Guild_Limit loop
            if Guilds (Index).Occupied
              and then Guilds (Index).Item.Id = Item.Id
            then
               Guilds (Index).Item := Item;
               Guilds (Index).Age := Clock;
               return;
            elsif not Guilds (Index).Occupied then
               Target := Index;
               exit;
            elsif Guilds (Index).Age < Guilds (Target).Age then
               Target := Index;
            end if;
         end loop;
         Guilds (Target) := (Occupied => True, Age => Clock, Item => Item);
      end Store_Guild;

      procedure Store_Channel (Item : Discord.Models.Channels.Channel) is
         Target : Positive := 1;
      begin
         Advance;
         for Index in 1 .. Channel_Limit loop
            if Channels (Index).Occupied
              and then Channels (Index).Item.Id = Item.Id
            then
               Channels (Index).Item := Item;
               Channels (Index).Age := Clock;
               return;
            elsif not Channels (Index).Occupied then
               Target := Index;
               exit;
            elsif Channels (Index).Age < Channels (Target).Age then
               Target := Index;
            end if;
         end loop;
         Channels (Target) := (Occupied => True, Age => Clock, Item => Item);
      end Store_Channel;

      procedure Find_User
        (Id    : Discord.Types.Snowflakes.Snowflake;
         Found : out Boolean;
         Item  : out Discord.Models.Users.User)
      is
      begin
         for Index in 1 .. User_Limit loop
            if Users (Index).Occupied and then Users (Index).Item.Id = Id then
               Advance;
               Users (Index).Age := Clock;
               Found := True;
               Item := Users (Index).Item;
               return;
            end if;
         end loop;
         Found := False;
      end Find_User;

      procedure Find_Guild
        (Id    : Discord.Types.Snowflakes.Snowflake;
         Found : out Boolean;
         Item  : out Discord.Models.Guilds.Guild)
      is
      begin
         for Index in 1 .. Guild_Limit loop
            if Guilds (Index).Occupied
              and then Guilds (Index).Item.Id = Id
            then
               Advance;
               Guilds (Index).Age := Clock;
               Found := True;
               Item := Guilds (Index).Item;
               return;
            end if;
         end loop;
         Found := False;
      end Find_Guild;

      procedure Find_Channel
        (Id    : Discord.Types.Snowflakes.Snowflake;
         Found : out Boolean;
         Item  : out Discord.Models.Channels.Channel)
      is
      begin
         for Index in 1 .. Channel_Limit loop
            if Channels (Index).Occupied
              and then Channels (Index).Item.Id = Id
            then
               Advance;
               Channels (Index).Age := Clock;
               Found := True;
               Item := Channels (Index).Item;
               return;
            end if;
         end loop;
         Found := False;
      end Find_Channel;

      procedure Remove_Guild (Id : Discord.Types.Snowflakes.Snowflake) is
      begin
         for Index in 1 .. Guild_Limit loop
            if Guilds (Index).Occupied
              and then Guilds (Index).Item.Id = Id
            then
               Guilds (Index).Occupied := False;
               Guilds (Index).Age := 0;
               return;
            end if;
         end loop;
      end Remove_Guild;

      procedure Remove_Channel (Id : Discord.Types.Snowflakes.Snowflake) is
      begin
         for Index in 1 .. Channel_Limit loop
            if Channels (Index).Occupied
              and then Channels (Index).Item.Id = Id
            then
               Channels (Index).Occupied := False;
               Channels (Index).Age := 0;
               return;
            end if;
         end loop;
      end Remove_Channel;

      function User_Count return Natural is
         Count : Natural := 0;
      begin
         for Index in 1 .. User_Limit loop
            if Users (Index).Occupied then
               Count := Count + 1;
            end if;
         end loop;
         return Count;
      end User_Count;

      function Guild_Count return Natural is
         Count : Natural := 0;
      begin
         for Index in 1 .. Guild_Limit loop
            if Guilds (Index).Occupied then
               Count := Count + 1;
            end if;
         end loop;
         return Count;
      end Guild_Count;

      function Channel_Count return Natural is
         Count : Natural := 0;
      begin
         for Index in 1 .. Channel_Limit loop
            if Channels (Index).Occupied then
               Count := Count + 1;
            end if;
         end loop;
         return Count;
      end Channel_Count;
   end Store_Data;

   procedure Configure
     (This     : in out Object;
      Settings : Options := (others => <>))
   is
   begin
      This.Data.Configure (Settings);
   end Configure;

   procedure Clear (This : in out Object) is
   begin
      This.Data.Clear;
   end Clear;

   procedure Store
     (This : in out Object;
      Item : Discord.Models.Users.User)
   is
   begin
      This.Data.Store_User (Item);
   end Store;

   procedure Store
     (This : in out Object;
      Item : Discord.Models.Guilds.Guild)
   is
   begin
      This.Data.Store_Guild (Item);
   end Store;

   procedure Store
     (This : in out Object;
      Item : Discord.Models.Channels.Channel)
   is
   begin
      This.Data.Store_Channel (Item);
   end Store;

   procedure Find
     (This  : in out Object;
      Id    : Discord.Types.Snowflakes.Snowflake;
      Found : out Boolean;
      Item  : out Discord.Models.Users.User)
   is
   begin
      This.Data.Find_User (Id, Found, Item);
   end Find;

   procedure Find
     (This  : in out Object;
      Id    : Discord.Types.Snowflakes.Snowflake;
      Found : out Boolean;
      Item  : out Discord.Models.Guilds.Guild)
   is
   begin
      This.Data.Find_Guild (Id, Found, Item);
   end Find;

   procedure Find
     (This  : in out Object;
      Id    : Discord.Types.Snowflakes.Snowflake;
      Found : out Boolean;
      Item  : out Discord.Models.Channels.Channel)
   is
   begin
      This.Data.Find_Channel (Id, Found, Item);
   end Find;

   procedure Remove_Guild
     (This : in out Object;
      Id   : Discord.Types.Snowflakes.Snowflake)
   is
   begin
      This.Data.Remove_Guild (Id);
   end Remove_Guild;

   procedure Remove_Channel
     (This : in out Object;
      Id   : Discord.Types.Snowflakes.Snowflake)
   is
   begin
      This.Data.Remove_Channel (Id);
   end Remove_Channel;

   function User_Count (This : Object) return Natural is
     (This.Data.User_Count);
   function Guild_Count (This : Object) return Natural is
     (This.Data.Guild_Count);
   function Channel_Count (This : Object) return Natural is
     (This.Data.Channel_Count);
end Discord.Cache;
