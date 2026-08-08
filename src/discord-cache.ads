with Discord.Models.Channels;
with Discord.Models.Guilds;
with Discord.Models.Users;
with Discord.Types.Snowflakes;

package Discord.Cache is
   Maximum_Entries : constant := 1_024;

   type Options is record
      User_Capacity    : Positive := 256;
      Guild_Capacity   : Positive := 256;
      Channel_Capacity : Positive := 512;
   end record;

   type Object is limited private;

   procedure Configure
     (This    : in out Object;
      Settings : Options := (others => <>));
   procedure Clear (This : in out Object);

   procedure Store
     (This : in out Object;
      Item : Discord.Models.Users.User);
   procedure Store
     (This : in out Object;
      Item : Discord.Models.Guilds.Guild);
   procedure Store
     (This : in out Object;
      Item : Discord.Models.Channels.Channel);

   procedure Find
     (This  : in out Object;
      Id    : Discord.Types.Snowflakes.Snowflake;
      Found : out Boolean;
      Item  : out Discord.Models.Users.User);
   procedure Find
     (This  : in out Object;
      Id    : Discord.Types.Snowflakes.Snowflake;
      Found : out Boolean;
      Item  : out Discord.Models.Guilds.Guild);
   procedure Find
     (This  : in out Object;
      Id    : Discord.Types.Snowflakes.Snowflake;
      Found : out Boolean;
      Item  : out Discord.Models.Channels.Channel);

   procedure Remove_Guild
     (This : in out Object;
      Id   : Discord.Types.Snowflakes.Snowflake);
   procedure Remove_Channel
     (This : in out Object;
      Id   : Discord.Types.Snowflakes.Snowflake);

   function User_Count (This : Object) return Natural;
   function Guild_Count (This : Object) return Natural;
   function Channel_Count (This : Object) return Natural;

private
   type User_Slot is record
      Occupied : Boolean := False;
      Age      : Natural := 0;
      Item     : Discord.Models.Users.User;
   end record;
   type Guild_Slot is record
      Occupied : Boolean := False;
      Age      : Natural := 0;
      Item     : Discord.Models.Guilds.Guild;
   end record;
   type Channel_Slot is record
      Occupied : Boolean := False;
      Age      : Natural := 0;
      Item     : Discord.Models.Channels.Channel;
   end record;

   type User_Slots is array (Positive range 1 .. Maximum_Entries) of User_Slot;
   type Guild_Slots is
     array (Positive range 1 .. Maximum_Entries) of Guild_Slot;
   type Channel_Slots is
     array (Positive range 1 .. Maximum_Entries) of Channel_Slot;

   protected type Store_Data is
      procedure Configure (Settings : Options);
      procedure Clear;
      procedure Store_User (Item : Discord.Models.Users.User);
      procedure Store_Guild (Item : Discord.Models.Guilds.Guild);
      procedure Store_Channel (Item : Discord.Models.Channels.Channel);
      procedure Find_User
        (Id    : Discord.Types.Snowflakes.Snowflake;
         Found : out Boolean;
         Item  : out Discord.Models.Users.User);
      procedure Find_Guild
        (Id    : Discord.Types.Snowflakes.Snowflake;
         Found : out Boolean;
         Item  : out Discord.Models.Guilds.Guild);
      procedure Find_Channel
        (Id    : Discord.Types.Snowflakes.Snowflake;
         Found : out Boolean;
         Item  : out Discord.Models.Channels.Channel);
      procedure Remove_Guild (Id : Discord.Types.Snowflakes.Snowflake);
      procedure Remove_Channel (Id : Discord.Types.Snowflakes.Snowflake);
      function User_Count return Natural;
      function Guild_Count return Natural;
      function Channel_Count return Natural;
   private
      Users       : User_Slots;
      Guilds      : Guild_Slots;
      Channels    : Channel_Slots;
      User_Limit  : Positive := 256;
      Guild_Limit : Positive := 256;
      Channel_Limit : Positive := 512;
      Clock       : Natural := 0;
   end Store_Data;

   type Object is limited record
      Data : Store_Data;
   end record;
end Discord.Cache;
