with Ada.Strings.Unbounded;
with Discord.JSON;
with Discord.Models.Interactions;
with Discord.REST;
with Discord.REST.Messages;

package Discord.Interactions is
   Ephemeral_Flag : constant Integer := 64;

   type Component is private;
   type Modal_Submission is private;
   type Autocomplete_Request is private;

   type Button_Style is (Primary, Secondary, Success, Danger);
   type Text_Input_Style is (Short, Paragraph);
   type Component_Definition is private;
   type Component_Definition_Array is
     array (Positive range <>) of Component_Definition;
   type Select_Choice is private;
   type Select_Choice_Array is array (Positive range <>) of Select_Choice;

   function Button
     (Custom_Id : String;
      Label     : String;
      Style     : Button_Style := Primary;
      Disabled  : Boolean := False)
      return Component_Definition;
   function Select_Option
     (Label       : String;
      Value       : String;
      Description : String := "";
      Default     : Boolean := False)
      return Select_Choice;
   function String_Select
     (Custom_Id   : String;
      Options     : Select_Choice_Array;
      Placeholder : String := "";
      Minimum     : Natural := 1;
      Maximum     : Positive := 1;
      Disabled    : Boolean := False)
      return Component_Definition;
   function Text_Input_Component
     (Custom_Id : String;
      Label     : String;
      Style     : Text_Input_Style := Short;
      Required  : Boolean := True)
      return Component_Definition;
   function Action_Row
     (Items : Component_Definition_Array)
      return Discord.JSON.Value;

   function Is_Component
     (Item : Discord.Models.Interactions.Interaction)
      return Boolean;
   function Is_Modal_Submission
     (Item : Discord.Models.Interactions.Interaction)
      return Boolean;
   function Is_Autocomplete
     (Item : Discord.Models.Interactions.Interaction)
      return Boolean;
   function Decode_Component
     (Item : Discord.Models.Interactions.Interaction)
      return Component;
   function Decode_Modal_Submission
     (Item : Discord.Models.Interactions.Interaction)
      return Modal_Submission;
   function Decode_Autocomplete
     (Item : Discord.Models.Interactions.Interaction)
      return Autocomplete_Request;
   function Custom_Id (Item : Component) return String;
   function Custom_Id (Item : Modal_Submission) return String;
   function Component_Type (Item : Component) return Integer;
   function Selected_Values (Item : Component) return Discord.JSON.Value;
   function Command_Name (Item : Autocomplete_Request) return String;
   function Focused_Name (Item : Autocomplete_Request) return String;
   function Focused_Value
     (Item : Autocomplete_Request)
      return Discord.JSON.Value;

   type Input_State is (Input_Missing, Input_Invalid, Input_Present);
   type Text_Input (State : Input_State := Input_Missing) is record
      case State is
         when Input_Present =>
            Value : Ada.Strings.Unbounded.Unbounded_String;
         when Input_Missing | Input_Invalid =>
            null;
      end case;
   end record;

   function Text_Input_Of
     (Item      : Modal_Submission;
      Custom_Id : String)
      return Text_Input;

   type Component_Handler is access procedure
     (API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction;
      Item        : Component);
   type Modal_Handler is access procedure
     (API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction;
      Item        : Modal_Submission);
   type Autocomplete_Handler is access procedure
     (API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction;
      Item        : Autocomplete_Request);

   type Component_Router is limited private;
   type Modal_Router is limited private;
   type Autocomplete_Router is limited private;

   procedure Register
     (This      : in out Component_Router;
      Custom_Id : String;
      Handler   : not null Component_Handler);
   procedure Register
     (This      : in out Modal_Router;
      Custom_Id : String;
      Handler   : not null Modal_Handler);
   procedure Register
     (This    : in out Autocomplete_Router;
      Name    : String;
      Handler : not null Autocomplete_Handler);
   function Dispatch
     (This        : Component_Router;
      API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction)
      return Boolean;
   function Dispatch
     (This        : Modal_Router;
      API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction)
      return Boolean;
   function Dispatch
     (This        : Autocomplete_Router;
      API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction)
      return Boolean;

   function Message_Response
     (Content   : String;
      Ephemeral : Boolean := False)
      return Discord.JSON.Value;
   function Deferred_Response
     (Ephemeral : Boolean := False)
      return Discord.JSON.Value;
   function Update_Message_Response
     (Content : String)
      return Discord.JSON.Value;
   function Deferred_Update_Response return Discord.JSON.Value;
   function Autocomplete_Response
     (Choices : Discord.JSON.Value)
      return Discord.JSON.Value;
   function Modal_Response
     (Custom_Id : String;
      Title     : String;
      Components : Discord.JSON.Value)
      return Discord.JSON.Value;

   function Reply
     (This      : in out Discord.REST.Client;
      Item      : Discord.Models.Interactions.Interaction;
      Content   : String;
      Ephemeral : Boolean := False)
      return Discord.REST.Result;
   function Defer
     (This      : in out Discord.REST.Client;
      Item      : Discord.Models.Interactions.Interaction;
      Ephemeral : Boolean := False)
      return Discord.REST.Result;
   function Autocomplete
     (This    : in out Discord.REST.Client;
      Item    : Discord.Models.Interactions.Interaction;
      Choices : Discord.JSON.Value)
      return Discord.REST.Result;
   function Reply_Invalid_Arguments
     (This    : in out Discord.REST.Client;
      Item    : Discord.Models.Interactions.Interaction;
      Detail  : String := "Invalid command arguments.")
      return Discord.REST.Result;

   function Edit_Original
     (This    : in out Discord.REST.Client;
      Item    : Discord.Models.Interactions.Interaction;
      Content : String)
      return Discord.REST.Messages.Message_Result;
   function Followup
     (This      : in out Discord.REST.Client;
      Item      : Discord.Models.Interactions.Interaction;
      Content   : String;
      Ephemeral : Boolean := False)
      return Discord.REST.Messages.Message_Result;

private
   type Component is record
      Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   type Modal_Submission is record
      Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   type Autocomplete_Request is record
      Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   type Component_Definition is record
      Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   type Select_Choice is record
      Data : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   Maximum_Routes : constant := 32;
   Maximum_Custom_Id_Length : constant := 100;

   type Component_Route is record
      Length  : Natural range 0 .. Maximum_Custom_Id_Length := 0;
      Id      : String (1 .. Maximum_Custom_Id_Length) := [others => ' '];
      Handler : Component_Handler := null;
   end record;
   type Component_Route_Array is
     array (Positive range 1 .. Maximum_Routes) of Component_Route;

   type Modal_Route is record
      Length  : Natural range 0 .. Maximum_Custom_Id_Length := 0;
      Id      : String (1 .. Maximum_Custom_Id_Length) := [others => ' '];
      Handler : Modal_Handler := null;
   end record;
   type Modal_Route_Array is
     array (Positive range 1 .. Maximum_Routes) of Modal_Route;

   type Autocomplete_Route is record
      Length  : Natural range 0 .. 32 := 0;
      Name    : String (1 .. 32) := [others => ' '];
      Handler : Autocomplete_Handler := null;
   end record;
   type Autocomplete_Route_Array is
     array (Positive range 1 .. Maximum_Routes) of Autocomplete_Route;

   type Component_Router is limited record
      Routes : Component_Route_Array;
      Count  : Natural range 0 .. Maximum_Routes := 0;
   end record;

   type Modal_Router is limited record
      Routes : Modal_Route_Array;
      Count  : Natural range 0 .. Maximum_Routes := 0;
   end record;

   type Autocomplete_Router is limited record
      Routes : Autocomplete_Route_Array;
      Count  : Natural range 0 .. Maximum_Routes := 0;
   end record;
end Discord.Interactions;
