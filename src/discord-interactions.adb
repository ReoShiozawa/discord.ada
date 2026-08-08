with Discord.Errors;
with Discord.REST.Interactions;

package body Discord.Interactions is
   use type Discord.JSON.Value_Kind;

   function Required_Custom_Id
     (Data    : Discord.JSON.Value;
      Context : String)
      return String
   is
   begin
      if Discord.JSON.Kind (Data) /= Discord.JSON.Object_Kind
        or else not Discord.JSON.Has_Field (Data, "custom_id")
        or else Discord.JSON.Kind (Discord.JSON.Field (Data, "custom_id"))
          /= Discord.JSON.String_Kind
      then
         raise Discord.Errors.Decode_Error with
           Context & " does not contain a string custom_id";
      end if;
      return Discord.JSON.As_String (Discord.JSON.Field (Data, "custom_id"));
   end Required_Custom_Id;

   function Is_Component
     (Item : Discord.Models.Interactions.Interaction)
      return Boolean
   is
     (Item.Kind = 3);

   function Is_Modal_Submission
     (Item : Discord.Models.Interactions.Interaction)
      return Boolean
   is
     (Item.Kind = 5);

   function Is_Autocomplete
     (Item : Discord.Models.Interactions.Interaction)
      return Boolean
   is
     (Item.Kind = 4);

   function Decode_Component
     (Item : Discord.Models.Interactions.Interaction)
      return Component
   is
   begin
      if not Is_Component (Item) then
         raise Discord.Errors.Decode_Error with
           "interaction is not a message component";
      end if;
      declare
         Unused : constant String :=
           Required_Custom_Id (Item.Data, "component interaction data");
         pragma Unreferenced (Unused);
      begin
         null;
      end;
      return (Data => Item.Data);
   end Decode_Component;

   function Decode_Modal_Submission
     (Item : Discord.Models.Interactions.Interaction)
      return Modal_Submission
   is
   begin
      if not Is_Modal_Submission (Item) then
         raise Discord.Errors.Decode_Error with
           "interaction is not a modal submission";
      end if;
      declare
         Unused : constant String :=
           Required_Custom_Id (Item.Data, "modal submission data");
         pragma Unreferenced (Unused);
      begin
         null;
      end;
      return (Data => Item.Data);
   end Decode_Modal_Submission;

   function Decode_Autocomplete
     (Item : Discord.Models.Interactions.Interaction)
      return Autocomplete_Request
   is
   begin
      if not Is_Autocomplete (Item) then
         raise Discord.Errors.Decode_Error with
           "interaction is not an autocomplete request";
      elsif Discord.JSON.Kind (Item.Data) /= Discord.JSON.Object_Kind then
         raise Discord.Errors.Decode_Error with
           "autocomplete interaction data is not an object";
      end if;
      if not Discord.JSON.Has_Field (Item.Data, "name")
        or else Discord.JSON.Kind (Discord.JSON.Field (Item.Data, "name"))
          /= Discord.JSON.String_Kind
      then
         raise Discord.Errors.Decode_Error with
           "autocomplete interaction data does not contain a command name";
      end if;
      return (Data => Item.Data);
   end Decode_Autocomplete;

   function Custom_Id (Item : Component) return String is
     (Required_Custom_Id (Item.Data, "component interaction data"));

   function Custom_Id (Item : Modal_Submission) return String is
     (Required_Custom_Id (Item.Data, "modal submission data"));

   function Component_Type (Item : Component) return Integer is
   begin
      if Discord.JSON.Has_Field (Item.Data, "component_type")
        and then Discord.JSON.Kind
          (Discord.JSON.Field (Item.Data, "component_type"))
            = Discord.JSON.Integer_Kind
      then
         return Discord.JSON.As_Integer
           (Discord.JSON.Field (Item.Data, "component_type"));
      end if;
      return 0;
   end Component_Type;

   function Selected_Values (Item : Component) return Discord.JSON.Value is
   begin
      if Discord.JSON.Has_Field (Item.Data, "values") then
         return Discord.JSON.Field (Item.Data, "values");
      end if;
      return Discord.JSON.Create_Array;
   end Selected_Values;

   function Command_Name (Item : Autocomplete_Request) return String is
   begin
      if Discord.JSON.Has_Field (Item.Data, "name")
        and then Discord.JSON.Kind (Discord.JSON.Field (Item.Data, "name"))
          = Discord.JSON.String_Kind
      then
         return
           Discord.JSON.As_String (Discord.JSON.Field (Item.Data, "name"));
      end if;
      return "";
   end Command_Name;

   type Located_Value is record
      Found : Boolean := False;
      Value : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   function Find_Input
     (Components : Discord.JSON.Value;
      Custom_Id  : String)
      return Located_Value
   is
   begin
      if Discord.JSON.Kind (Components) /= Discord.JSON.Array_Kind then
         return (Found => False, Value => Discord.JSON.Null_Value);
      end if;
      for Index in 1 .. Discord.JSON.Length (Components) loop
         declare
            Candidate : constant Discord.JSON.Value :=
              Discord.JSON.Element (Components, Index);
         begin
            if Discord.JSON.Kind (Candidate) = Discord.JSON.Object_Kind then
               if Discord.JSON.Has_Field (Candidate, "custom_id")
                 and then Discord.JSON.Kind
                   (Discord.JSON.Field (Candidate, "custom_id"))
                     = Discord.JSON.String_Kind
                 and then Discord.JSON.As_String
                   (Discord.JSON.Field (Candidate, "custom_id")) = Custom_Id
               then
                  if Discord.JSON.Has_Field (Candidate, "value") then
                     return
                       (Found => True,
                        Value => Discord.JSON.Field (Candidate, "value"));
                  end if;
                  return (Found => True, Value => Discord.JSON.Null_Value);
               end if;
               if Discord.JSON.Has_Field (Candidate, "components") then
                  declare
                     Nested : constant Located_Value :=
                       Find_Input
                         (Discord.JSON.Field (Candidate, "components"),
                          Custom_Id);
                  begin
                     if Nested.Found then
                        return Nested;
                     end if;
                  end;
               end if;
            end if;
         end;
      end loop;
      return (Found => False, Value => Discord.JSON.Null_Value);
   end Find_Input;

   function Find_Focused
     (Options : Discord.JSON.Value)
      return Located_Value
   is
   begin
      if Discord.JSON.Kind (Options) /= Discord.JSON.Array_Kind then
         return (Found => False, Value => Discord.JSON.Null_Value);
      end if;
      for Index in 1 .. Discord.JSON.Length (Options) loop
         declare
            Candidate : constant Discord.JSON.Value :=
              Discord.JSON.Element (Options, Index);
         begin
            if Discord.JSON.Kind (Candidate) = Discord.JSON.Object_Kind then
               if Discord.JSON.Has_Field (Candidate, "focused")
                 and then Discord.JSON.Kind
                   (Discord.JSON.Field (Candidate, "focused"))
                     = Discord.JSON.Boolean_Kind
                 and then Discord.JSON.As_Boolean
                   (Discord.JSON.Field (Candidate, "focused"))
               then
                  return (Found => True, Value => Candidate);
               end if;
               if Discord.JSON.Has_Field (Candidate, "options") then
                  declare
                     Nested : constant Located_Value :=
                       Find_Focused
                         (Discord.JSON.Field (Candidate, "options"));
                  begin
                     if Nested.Found then
                        return Nested;
                     end if;
                  end;
               end if;
            end if;
         end;
      end loop;
      return (Found => False, Value => Discord.JSON.Null_Value);
   end Find_Focused;

   function Focused_Option
     (Item : Autocomplete_Request)
      return Located_Value
   is
   begin
      if Discord.JSON.Has_Field (Item.Data, "options") then
         return Find_Focused (Discord.JSON.Field (Item.Data, "options"));
      end if;
      return (Found => False, Value => Discord.JSON.Null_Value);
   end Focused_Option;

   function Focused_Name (Item : Autocomplete_Request) return String is
      Focused : constant Located_Value := Focused_Option (Item);
   begin
      if Focused.Found
        and then Discord.JSON.Has_Field (Focused.Value, "name")
        and then Discord.JSON.Kind (Discord.JSON.Field (Focused.Value, "name"))
          = Discord.JSON.String_Kind
      then
         return
           Discord.JSON.As_String
             (Discord.JSON.Field (Focused.Value, "name"));
      end if;
      return "";
   end Focused_Name;

   function Focused_Value
     (Item : Autocomplete_Request)
      return Discord.JSON.Value
   is
      Focused : constant Located_Value := Focused_Option (Item);
   begin
      if Focused.Found
        and then Discord.JSON.Has_Field (Focused.Value, "value")
      then
         return Discord.JSON.Field (Focused.Value, "value");
      end if;
      return Discord.JSON.Null_Value;
   end Focused_Value;

   function Text_Input_Of
     (Item      : Modal_Submission;
      Custom_Id : String)
      return Text_Input
   is
      Located : Located_Value;
   begin
      if not Discord.JSON.Has_Field (Item.Data, "components") then
         return (State => Input_Missing);
      end if;
      Located := Find_Input
        (Discord.JSON.Field (Item.Data, "components"), Custom_Id);
      if not Located.Found then
         return (State => Input_Missing);
      elsif Discord.JSON.Kind (Located.Value) /= Discord.JSON.String_Kind then
         return (State => Input_Invalid);
      end if;
      return
        (State => Input_Present,
         Value => Ada.Strings.Unbounded.To_Unbounded_String
           (Discord.JSON.As_String (Located.Value)));
   end Text_Input_Of;

   procedure Check_Custom_Id (Value : String) is
   begin
      if Value'Length = 0 or else Value'Length > Maximum_Custom_Id_Length then
         raise Discord.Errors.Configuration_Error with
           "custom ID must contain 1 to 100 characters";
      end if;
   end Check_Custom_Id;

   function Button_Code (Style : Button_Style) return Integer is
     (case Style is
         when Primary   => 1,
         when Secondary => 2,
         when Success   => 3,
         when Danger    => 4);

   function Text_Input_Code (Style : Text_Input_Style) return Integer is
     (case Style is
         when Short     => 1,
         when Paragraph => 2);

   procedure Check_Label (Value : String; Context : String) is
   begin
      if Value'Length = 0 or else Value'Length > 45 then
         raise Discord.Errors.Configuration_Error with
           Context & " label must contain 1 to 45 characters";
      end if;
   end Check_Label;

   function Button
     (Custom_Id : String;
      Label     : String;
      Style     : Button_Style := Primary;
      Disabled  : Boolean := False)
      return Component_Definition
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Check_Custom_Id (Custom_Id);
      Check_Label (Label, "button");
      Discord.JSON.Set_Field (Data, "type", 2);
      Discord.JSON.Set_Field (Data, "custom_id", Custom_Id);
      Discord.JSON.Set_Field (Data, "label", Label);
      Discord.JSON.Set_Field (Data, "style", Button_Code (Style));
      Discord.JSON.Set_Field (Data, "disabled", Disabled);
      return (Data => Data);
   end Button;

   function Select_Option
     (Label       : String;
      Value       : String;
      Description : String := "";
      Default     : Boolean := False)
      return Select_Choice
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Check_Label (Label, "select option");
      if Value'Length = 0 or else Value'Length > 100 then
         raise Discord.Errors.Configuration_Error with
           "select option value must contain 1 to 100 characters";
      end if;
      if Description'Length > 100 then
         raise Discord.Errors.Configuration_Error with
           "select option description cannot exceed 100 characters";
      end if;
      Discord.JSON.Set_Field (Data, "label", Label);
      Discord.JSON.Set_Field (Data, "value", Value);
      if Description'Length > 0 then
         Discord.JSON.Set_Field (Data, "description", Description);
      end if;
      Discord.JSON.Set_Field (Data, "default", Default);
      return (Data => Data);
   end Select_Option;

   function String_Select
     (Custom_Id   : String;
      Options     : Select_Choice_Array;
      Placeholder : String := "";
      Minimum     : Natural := 1;
      Maximum     : Positive := 1;
      Disabled    : Boolean := False)
      return Component_Definition
   is
      Data    : Discord.JSON.Value := Discord.JSON.Create_Object;
      Choices : Discord.JSON.Value := Discord.JSON.Create_Array;
   begin
      Check_Custom_Id (Custom_Id);
      if Options'Length = 0 or else Options'Length > 25 then
         raise Discord.Errors.Configuration_Error with
           "a string select must contain 1 to 25 options";
      elsif Minimum > Maximum or else Maximum > Options'Length then
         raise Discord.Errors.Configuration_Error with
           "string select minimum and maximum values are invalid";
      elsif Placeholder'Length > 150 then
         raise Discord.Errors.Configuration_Error with
           "string select placeholder cannot exceed 150 characters";
      end if;
      for Item of Options loop
         Discord.JSON.Append (Choices, Item.Data);
      end loop;
      Discord.JSON.Set_Field (Data, "type", 3);
      Discord.JSON.Set_Field (Data, "custom_id", Custom_Id);
      Discord.JSON.Set_Field (Data, "options", Choices);
      Discord.JSON.Set_Field (Data, "min_values", Integer (Minimum));
      Discord.JSON.Set_Field (Data, "max_values", Integer (Maximum));
      Discord.JSON.Set_Field (Data, "disabled", Disabled);
      if Placeholder'Length > 0 then
         Discord.JSON.Set_Field (Data, "placeholder", Placeholder);
      end if;
      return (Data => Data);
   end String_Select;

   function Text_Input_Component
     (Custom_Id : String;
      Label     : String;
      Style     : Text_Input_Style := Short;
      Required  : Boolean := True)
      return Component_Definition
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Check_Custom_Id (Custom_Id);
      Check_Label (Label, "text input");
      Discord.JSON.Set_Field (Data, "type", 4);
      Discord.JSON.Set_Field (Data, "custom_id", Custom_Id);
      Discord.JSON.Set_Field (Data, "label", Label);
      Discord.JSON.Set_Field (Data, "style", Text_Input_Code (Style));
      Discord.JSON.Set_Field (Data, "required", Required);
      return (Data => Data);
   end Text_Input_Component;

   function Action_Row
     (Items : Component_Definition_Array)
      return Discord.JSON.Value
   is
      Data       : Discord.JSON.Value := Discord.JSON.Create_Object;
      Components : Discord.JSON.Value := Discord.JSON.Create_Array;
   begin
      if Items'Length = 0 or else Items'Length > 5 then
         raise Discord.Errors.Configuration_Error with
           "an action row must contain 1 to 5 components";
      end if;
      for Item of Items loop
         Discord.JSON.Append (Components, Item.Data);
      end loop;
      Discord.JSON.Set_Field (Data, "type", 1);
      Discord.JSON.Set_Field (Data, "components", Components);
      return Data;
   end Action_Row;

   procedure Register
     (This      : in out Component_Router;
      Custom_Id : String;
      Handler   : not null Component_Handler)
   is
   begin
      Check_Custom_Id (Custom_Id);
      for Index in 1 .. This.Count loop
         if This.Routes (Index).Length = Custom_Id'Length
           and then This.Routes (Index).Id (1 .. Custom_Id'Length) = Custom_Id
         then
            raise Discord.Errors.Configuration_Error with
              "a handler is already registered for this component custom ID";
         end if;
      end loop;
      if This.Count = Maximum_Routes then
         raise Discord.Errors.Configuration_Error with
           "component router is full";
      end if;
      This.Count := This.Count + 1;
      This.Routes (This.Count).Length := Custom_Id'Length;
      This.Routes (This.Count).Id (1 .. Custom_Id'Length) := Custom_Id;
      This.Routes (This.Count).Handler := Handler;
   end Register;

   procedure Register
     (This      : in out Modal_Router;
      Custom_Id : String;
      Handler   : not null Modal_Handler)
   is
   begin
      Check_Custom_Id (Custom_Id);
      for Index in 1 .. This.Count loop
         if This.Routes (Index).Length = Custom_Id'Length
           and then This.Routes (Index).Id (1 .. Custom_Id'Length) = Custom_Id
         then
            raise Discord.Errors.Configuration_Error with
              "a handler is already registered for this modal custom ID";
         end if;
      end loop;
      if This.Count = Maximum_Routes then
         raise Discord.Errors.Configuration_Error with "modal router is full";
      end if;
      This.Count := This.Count + 1;
      This.Routes (This.Count).Length := Custom_Id'Length;
      This.Routes (This.Count).Id (1 .. Custom_Id'Length) := Custom_Id;
      This.Routes (This.Count).Handler := Handler;
   end Register;

   procedure Register
     (This    : in out Autocomplete_Router;
      Name    : String;
      Handler : not null Autocomplete_Handler)
   is
   begin
      if Name'Length = 0 or else Name'Length > 32 then
         raise Discord.Errors.Configuration_Error with
           "autocomplete command name must contain 1 to 32 characters";
      end if;
      for Index in 1 .. This.Count loop
         if This.Routes (Index).Length = Name'Length
           and then This.Routes (Index).Name (1 .. Name'Length) = Name
         then
            raise Discord.Errors.Configuration_Error with
              "a handler is already registered for this autocomplete command";
         end if;
      end loop;
      if This.Count = Maximum_Routes then
         raise Discord.Errors.Configuration_Error with
           "autocomplete router is full";
      end if;
      This.Count := This.Count + 1;
      This.Routes (This.Count).Length := Name'Length;
      This.Routes (This.Count).Name (1 .. Name'Length) := Name;
      This.Routes (This.Count).Handler := Handler;
   end Register;

   function Dispatch
     (This        : Component_Router;
      API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction)
      return Boolean
   is
   begin
      if not Is_Component (Interaction) then
         return False;
      end if;
      declare
         Item : constant Component := Decode_Component (Interaction);
         Id   : constant String := Custom_Id (Item);
      begin
         for Index in 1 .. This.Count loop
            if This.Routes (Index).Length = Id'Length
              and then This.Routes (Index).Id (1 .. Id'Length) = Id
            then
               This.Routes (Index).Handler.all (API, Interaction, Item);
               return True;
            end if;
         end loop;
         return False;
      end;
   end Dispatch;

   function Dispatch
     (This        : Modal_Router;
      API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction)
      return Boolean
   is
   begin
      if not Is_Modal_Submission (Interaction) then
         return False;
      end if;
      declare
         Item : constant Modal_Submission :=
           Decode_Modal_Submission (Interaction);
         Id   : constant String := Custom_Id (Item);
      begin
         for Index in 1 .. This.Count loop
            if This.Routes (Index).Length = Id'Length
              and then This.Routes (Index).Id (1 .. Id'Length) = Id
            then
               This.Routes (Index).Handler.all (API, Interaction, Item);
               return True;
            end if;
         end loop;
         return False;
      end;
   end Dispatch;

   function Dispatch
     (This        : Autocomplete_Router;
      API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction)
      return Boolean
   is
   begin
      if not Is_Autocomplete (Interaction) then
         return False;
      end if;
      declare
         Item : constant Autocomplete_Request :=
           Decode_Autocomplete (Interaction);
         Name : constant String := Command_Name (Item);
      begin
         for Index in 1 .. This.Count loop
            if This.Routes (Index).Length = Name'Length
              and then This.Routes (Index).Name (1 .. Name'Length) = Name
            then
               This.Routes (Index).Handler.all (API, Interaction, Item);
               return True;
            end if;
         end loop;
         return False;
      end;
   end Dispatch;

   function Callback
     (Kind : Integer;
      Data : Discord.JSON.Value)
      return Discord.JSON.Value
   is
      Result : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field (Result, "type", Kind);
      Discord.JSON.Set_Field (Result, "data", Data);
      return Result;
   end Callback;

   function Message_Data
     (Content   : String;
      Ephemeral : Boolean)
      return Discord.JSON.Value
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field (Data, "content", Content);
      if Ephemeral then
         Discord.JSON.Set_Field (Data, "flags", Ephemeral_Flag);
      end if;
      return Data;
   end Message_Data;

   function Message_Response
     (Content   : String;
      Ephemeral : Boolean := False)
      return Discord.JSON.Value
   is
     (Callback (4, Message_Data (Content, Ephemeral)));

   function Deferred_Response
     (Ephemeral : Boolean := False)
      return Discord.JSON.Value
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      if Ephemeral then
         Discord.JSON.Set_Field (Data, "flags", Ephemeral_Flag);
      end if;
      return Callback (5, Data);
   end Deferred_Response;

   function Update_Message_Response
     (Content : String)
      return Discord.JSON.Value
   is
     (Callback (7, Message_Data (Content, False)));

   function Deferred_Update_Response return Discord.JSON.Value is
     (Callback (6, Discord.JSON.Create_Object));

   function Autocomplete_Response
     (Choices : Discord.JSON.Value)
      return Discord.JSON.Value
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field (Data, "choices", Choices);
      return Callback (8, Data);
   end Autocomplete_Response;

   function Modal_Response
     (Custom_Id : String;
      Title     : String;
      Components : Discord.JSON.Value)
      return Discord.JSON.Value
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field (Data, "custom_id", Custom_Id);
      Discord.JSON.Set_Field (Data, "title", Title);
      Discord.JSON.Set_Field (Data, "components", Components);
      return Callback (9, Data);
   end Modal_Response;

   function Reply
     (This      : in out Discord.REST.Client;
      Item      : Discord.Models.Interactions.Interaction;
      Content   : String;
      Ephemeral : Boolean := False)
      return Discord.REST.Result
   is
   begin
      return Discord.REST.Interactions.Create_Callback
        (This,
         Item.Id,
         Ada.Strings.Unbounded.To_String (Item.Token),
         Message_Response (Content, Ephemeral));
   end Reply;

   function Defer
     (This      : in out Discord.REST.Client;
      Item      : Discord.Models.Interactions.Interaction;
      Ephemeral : Boolean := False)
      return Discord.REST.Result
   is
   begin
      return Discord.REST.Interactions.Create_Callback
        (This,
         Item.Id,
         Ada.Strings.Unbounded.To_String (Item.Token),
         Deferred_Response (Ephemeral));
   end Defer;

   function Autocomplete
     (This    : in out Discord.REST.Client;
      Item    : Discord.Models.Interactions.Interaction;
      Choices : Discord.JSON.Value)
      return Discord.REST.Result
   is
   begin
      return Discord.REST.Interactions.Create_Callback
        (This,
         Item.Id,
         Ada.Strings.Unbounded.To_String (Item.Token),
         Autocomplete_Response (Choices));
   end Autocomplete;

   function Reply_Invalid_Arguments
     (This    : in out Discord.REST.Client;
      Item    : Discord.Models.Interactions.Interaction;
      Detail  : String := "Invalid command arguments.")
      return Discord.REST.Result
   is
     (Reply (This, Item, Detail, Ephemeral => True));

   function Edit_Original
     (This    : in out Discord.REST.Client;
      Item    : Discord.Models.Interactions.Interaction;
      Content : String)
      return Discord.REST.Messages.Message_Result
   is
      Data : constant Discord.JSON.Value := Message_Data (Content, False);
   begin
      return Discord.REST.Interactions.Edit_Original_Response
        (This,
         Item.Application_Id,
         Ada.Strings.Unbounded.To_String (Item.Token),
         Data);
   end Edit_Original;

   function Followup
     (This      : in out Discord.REST.Client;
      Item      : Discord.Models.Interactions.Interaction;
      Content   : String;
      Ephemeral : Boolean := False)
      return Discord.REST.Messages.Message_Result
   is
   begin
      return Discord.REST.Interactions.Create_Followup
        (This,
         Item.Application_Id,
         Ada.Strings.Unbounded.To_String (Item.Token),
         Message_Data (Content, Ephemeral));
   end Followup;
end Discord.Interactions;
