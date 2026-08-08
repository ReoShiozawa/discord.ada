with Ada.Strings.Unbounded;
with Discord.JSON;
with Discord.Models.Interactions;
with Discord.REST;
with Discord.Types.Snowflakes;

package Discord.Commands is
   --  High-level application command declarations and invocation decoding.
   --  Register handlers before starting a multi-worker Gateway dispatcher.

   type Command_Kind is (Chat_Input, User_Command, Message_Command);

   type Option_Kind is
     (Subcommand,
      Subcommand_Group,
      String_Option,
      Integer_Option,
      Boolean_Option,
      User_Option,
      Channel_Option,
      Role_Option,
      Mentionable_Option,
      Number_Option,
      Attachment_Option);

   type Definition is private;
   type Definition_Array is array (Positive range <>) of Definition;
   type Option is private;
   type Option_Array is array (Positive range <>) of Option;

   function Chat_Input_Command
     (Name        : String;
      Description : String)
      return Definition;
   function User_Command (Name : String) return Definition;
   function Message_Command (Name : String) return Definition;

   function Value_Option
     (Name        : String;
      Description : String;
      Kind        : Option_Kind;
      Required    : Boolean := False)
      return Option;
   function Subcommand_Option
     (Name        : String;
      Description : String;
      Options     : Option_Array)
      return Option;
   function Group_Option
     (Name        : String;
      Description : String;
      Options     : Option_Array)
      return Option;

   procedure Add_Option
     (Command : in out Definition;
      Item    : Option);

   function Encode (Item : Definition) return Discord.JSON.Value;

   function Register_Guild
     (This           : in out Discord.REST.Client;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Guild_Id       : Discord.Types.Snowflakes.Snowflake;
      Items          : Definition_Array)
      return Discord.REST.JSON_Result;

   type Invocation is private;

   function Is_Application_Command
     (Item : Discord.Models.Interactions.Interaction)
      return Boolean;
   function Decode
     (Item : Discord.Models.Interactions.Interaction)
      return Invocation;
   function Name (Item : Invocation) return String;
   function Kind (Item : Invocation) return Command_Kind;

   type Argument_State is
     (Argument_Missing, Argument_Invalid, Argument_Present);

   type String_Argument (State : Argument_State := Argument_Missing) is record
      case State is
         when Argument_Present =>
            Value : Ada.Strings.Unbounded.Unbounded_String;
         when Argument_Missing | Argument_Invalid =>
            null;
      end case;
   end record;

   type Integer_Argument (State : Argument_State := Argument_Missing) is record
      case State is
         when Argument_Present =>
            Value : Long_Long_Integer;
         when Argument_Missing | Argument_Invalid =>
            null;
      end case;
   end record;

   type Boolean_Argument (State : Argument_State := Argument_Missing) is record
      case State is
         when Argument_Present =>
            Value : Boolean;
         when Argument_Missing | Argument_Invalid =>
            null;
      end case;
   end record;

   function String_Argument_Of
     (Item : Invocation;
      Name : String)
      return String_Argument;
   function Integer_Argument_Of
     (Item : Invocation;
      Name : String)
      return Integer_Argument;
   function Boolean_Argument_Of
     (Item : Invocation;
      Name : String)
      return Boolean_Argument;

   type Command_Handler is access procedure
     (API        : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction;
      Arguments   : Invocation);

   type Router is limited private;

   procedure Register
     (This    : in out Router;
      Name    : String;
      Handler : not null Command_Handler);
   function Dispatch
     (This        : Router;
      API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction)
      return Boolean;

private
   type Definition is record
      Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   type Option is record
      Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   type Invocation is record
      Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   Maximum_Routes : constant := 32;
   Maximum_Name_Length : constant := 32;

   type Route is record
      Length  : Natural range 0 .. Maximum_Name_Length := 0;
      Name    : String (1 .. Maximum_Name_Length) := [others => ' '];
      Handler : Command_Handler := null;
   end record;
   type Route_Array is array (Positive range 1 .. Maximum_Routes) of Route;

   type Router is limited record
      Routes : Route_Array;
      Count  : Natural range 0 .. Maximum_Routes := 0;
   end record;
end Discord.Commands;
