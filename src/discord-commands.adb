with Discord.Errors;
with Discord.REST.Commands;

package body Discord.Commands is
   use type Discord.JSON.Value_Kind;

   function Kind_Code (Item : Command_Kind) return Integer is
     (case Item is
         when Chat_Input      => 1,
         when User_Command    => 2,
         when Message_Command => 3);

   function Option_Code (Item : Option_Kind) return Integer is
     (case Item is
         when Subcommand       => 1,
         when Subcommand_Group => 2,
         when String_Option    => 3,
         when Integer_Option   => 4,
         when Boolean_Option   => 5,
         when User_Option      => 6,
         when Channel_Option   => 7,
         when Role_Option      => 8,
         when Mentionable_Option => 9,
         when Number_Option    => 10,
         when Attachment_Option => 11);

   procedure Check_Name (Value : String; Context : String) is
   begin
      if Value'Length = 0 or else Value'Length > Maximum_Name_Length then
         raise Discord.Errors.Configuration_Error with
           Context & " name must contain 1 to 32 characters";
      end if;
   end Check_Name;

   function Create_Definition
     (Name        : String;
      Description : String;
      Kind        : Command_Kind)
      return Definition
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Check_Name (Name, "command");
      Discord.JSON.Set_Field (Data, "name", Name);
      Discord.JSON.Set_Field (Data, "type", Kind_Code (Kind));
      if Kind = Chat_Input then
         if Description'Length = 0 or else Description'Length > 100 then
            raise Discord.Errors.Configuration_Error with
              "chat input command description must contain 1 to 100"
              & " characters";
         end if;
         Discord.JSON.Set_Field (Data, "description", Description);
      end if;
      Discord.JSON.Set_Field (Data, "options", Discord.JSON.Create_Array);
      return (Data => Data);
   end Create_Definition;

   function Chat_Input_Command
     (Name        : String;
      Description : String)
      return Definition
   is
     (Create_Definition (Name, Description, Chat_Input));

   function User_Command (Name : String) return Definition is
     (Create_Definition (Name, "", User_Command));

   function Message_Command (Name : String) return Definition is
     (Create_Definition (Name, "", Message_Command));

   function Value_Option
     (Name        : String;
      Description : String;
      Kind        : Option_Kind;
      Required    : Boolean := False)
      return Option
   is
      Data : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      if Kind in Subcommand | Subcommand_Group then
         raise Discord.Errors.Configuration_Error with
           "use Subcommand_Option or Group_Option for nested options";
      end if;
      Check_Name (Name, "option");
      if Description'Length = 0 or else Description'Length > 100 then
         raise Discord.Errors.Configuration_Error with
           "option description must contain 1 to 100 characters";
      end if;
      Discord.JSON.Set_Field (Data, "name", Name);
      Discord.JSON.Set_Field (Data, "description", Description);
      Discord.JSON.Set_Field (Data, "type", Option_Code (Kind));
      Discord.JSON.Set_Field (Data, "required", Required);
      return (Data => Data);
   end Value_Option;

   function Nested_Option
     (Name        : String;
      Description : String;
      Kind        : Option_Kind;
      Items       : Option_Array)
      return Option
   is
      Data    : Discord.JSON.Value := Discord.JSON.Create_Object;
      Options : Discord.JSON.Value := Discord.JSON.Create_Array;
   begin
      Check_Name (Name, "option");
      if Description'Length = 0 or else Description'Length > 100 then
         raise Discord.Errors.Configuration_Error with
           "option description must contain 1 to 100 characters";
      end if;
      for Item of Items loop
         Discord.JSON.Append (Options, Item.Data);
      end loop;
      Discord.JSON.Set_Field (Data, "name", Name);
      Discord.JSON.Set_Field (Data, "description", Description);
      Discord.JSON.Set_Field (Data, "type", Option_Code (Kind));
      Discord.JSON.Set_Field (Data, "options", Options);
      return (Data => Data);
   end Nested_Option;

   function Subcommand_Option
     (Name        : String;
      Description : String;
      Options     : Option_Array)
      return Option
   is
     (Nested_Option (Name, Description, Subcommand, Options));

   function Group_Option
     (Name        : String;
      Description : String;
      Options     : Option_Array)
      return Option
   is
     (Nested_Option (Name, Description, Subcommand_Group, Options));

   procedure Add_Option
     (Command : in out Definition;
      Item    : Option)
   is
      Options : Discord.JSON.Value;
   begin
      if Discord.JSON.Kind (Command.Data) /= Discord.JSON.Object_Kind then
         raise Discord.Errors.Configuration_Error with
           "command is not initialized";
      end if;
      Options := Discord.JSON.Field (Command.Data, "options");
      if Discord.JSON.Length (Options) >= 25 then
         raise Discord.Errors.Configuration_Error with
           "a command cannot contain more than 25 options";
      end if;
      Discord.JSON.Append (Options, Item.Data);
      Discord.JSON.Set_Field (Command.Data, "options", Options);
   end Add_Option;

   function Encode (Item : Definition) return Discord.JSON.Value is
     (Item.Data);

   function Register_Guild
     (This           : in out Discord.REST.Client;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Guild_Id       : Discord.Types.Snowflakes.Snowflake;
      Items          : Definition_Array)
      return Discord.REST.JSON_Result
   is
      Payload : Discord.JSON.Value := Discord.JSON.Create_Array;
   begin
      for Item of Items loop
         Discord.JSON.Append (Payload, Encode (Item));
      end loop;
      return Discord.REST.Commands.Bulk_Overwrite_Guild_Commands
        (This, Application_Id, Guild_Id, Payload);
   end Register_Guild;

   function Is_Application_Command
     (Item : Discord.Models.Interactions.Interaction)
      return Boolean
   is
     (Item.Kind = 2);

   function Decode
     (Item : Discord.Models.Interactions.Interaction)
      return Invocation
   is
   begin
      if not Is_Application_Command (Item) then
         raise Discord.Errors.Decode_Error with
           "interaction is not an application command";
      elsif Discord.JSON.Kind (Item.Data) /= Discord.JSON.Object_Kind then
         raise Discord.Errors.Decode_Error with
           "application command data is not an object";
      end if;
      return (Data => Item.Data);
   end Decode;

   function Name (Item : Invocation) return String is
   begin
      if Discord.JSON.Has_Field (Item.Data, "name")
        and then Discord.JSON.Kind (Discord.JSON.Field (Item.Data, "name"))
          = Discord.JSON.String_Kind
      then
         return
           Discord.JSON.As_String (Discord.JSON.Field (Item.Data, "name"));
      end if;
      return "";
   end Name;

   function Kind (Item : Invocation) return Command_Kind is
      Code : Integer := 1;
   begin
      if Discord.JSON.Has_Field (Item.Data, "type")
        and then Discord.JSON.Kind (Discord.JSON.Field (Item.Data, "type"))
          = Discord.JSON.Integer_Kind
      then
         Code :=
           Discord.JSON.As_Integer (Discord.JSON.Field (Item.Data, "type"));
      end if;
      case Code is
         when 2 => return User_Command;
         when 3 => return Message_Command;
         when others => return Chat_Input;
      end case;
   end Kind;

   type Located_Value is record
      Found : Boolean := False;
      Value : Discord.JSON.Value := Discord.JSON.Null_Value;
   end record;

   function Find_Option
     (Options : Discord.JSON.Value;
      Name    : String)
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
               if Discord.JSON.Has_Field (Candidate, "name")
                 and then Discord.JSON.Kind
                   (Discord.JSON.Field (Candidate, "name"))
                     = Discord.JSON.String_Kind
                 and then Discord.JSON.As_String
                   (Discord.JSON.Field (Candidate, "name")) = Name
                 and then Discord.JSON.Has_Field (Candidate, "value")
               then
                  return
                    (Found => True,
                     Value => Discord.JSON.Field (Candidate, "value"));
               end if;
               if Discord.JSON.Has_Field (Candidate, "options") then
                  declare
                     Nested : constant Located_Value :=
                       Find_Option
                         (Discord.JSON.Field (Candidate, "options"), Name);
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
   end Find_Option;

   function Locate (Item : Invocation; Name : String) return Located_Value is
   begin
      if Discord.JSON.Has_Field (Item.Data, "options") then
         return Find_Option (Discord.JSON.Field (Item.Data, "options"), Name);
      end if;
      return (Found => False, Value => Discord.JSON.Null_Value);
   end Locate;

   function String_Argument_Of
     (Item : Invocation;
      Name : String)
      return String_Argument
   is
      Located : constant Located_Value := Locate (Item, Name);
   begin
      if not Located.Found then
         return (State => Argument_Missing);
      elsif Discord.JSON.Kind (Located.Value) /= Discord.JSON.String_Kind then
         return (State => Argument_Invalid);
      end if;
      return
        (State => Argument_Present,
         Value => Ada.Strings.Unbounded.To_Unbounded_String
           (Discord.JSON.As_String (Located.Value)));
   end String_Argument_Of;

   function Integer_Argument_Of
     (Item : Invocation;
      Name : String)
      return Integer_Argument
   is
      Located : constant Located_Value := Locate (Item, Name);
   begin
      if not Located.Found then
         return (State => Argument_Missing);
      elsif Discord.JSON.Kind (Located.Value) /= Discord.JSON.Integer_Kind then
         return (State => Argument_Invalid);
      end if;
      return
        (State => Argument_Present,
         Value => Discord.JSON.As_Long_Long_Integer (Located.Value));
   end Integer_Argument_Of;

   function Boolean_Argument_Of
     (Item : Invocation;
      Name : String)
      return Boolean_Argument
   is
      Located : constant Located_Value := Locate (Item, Name);
   begin
      if not Located.Found then
         return (State => Argument_Missing);
      elsif Discord.JSON.Kind (Located.Value) /= Discord.JSON.Boolean_Kind then
         return (State => Argument_Invalid);
      end if;
      return
        (State => Argument_Present,
         Value => Discord.JSON.As_Boolean (Located.Value));
   end Boolean_Argument_Of;

   procedure Register
     (This    : in out Router;
      Name    : String;
      Handler : not null Command_Handler)
   is
   begin
      Check_Name (Name, "route");
      for Index in 1 .. This.Count loop
         if This.Routes (Index).Length = Name'Length
           and then This.Routes (Index).Name (1 .. Name'Length) = Name
         then
            raise Discord.Errors.Configuration_Error with
              "a handler is already registered for command '" & Name & "'";
         end if;
      end loop;
      if This.Count = Maximum_Routes then
         raise Discord.Errors.Configuration_Error with
           "command router is full";
      end if;
      This.Count := This.Count + 1;
      This.Routes (This.Count).Length := Name'Length;
      This.Routes (This.Count).Name (1 .. Name'Length) := Name;
      This.Routes (This.Count).Handler := Handler;
   end Register;

   function Dispatch
     (This        : Router;
      API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction)
      return Boolean
   is
   begin
      if not Is_Application_Command (Interaction) then
         return False;
      end if;
      declare
         Arguments : constant Invocation := Decode (Interaction);
         Command_Name : constant String := Name (Arguments);
      begin
         for Index in 1 .. This.Count loop
            if This.Routes (Index).Length = Command_Name'Length
              and then This.Routes (Index).Name (1 .. Command_Name'Length)
                = Command_Name
            then
               This.Routes (Index).Handler.all (API, Interaction, Arguments);
               return True;
            end if;
         end loop;
         return False;
      end;
   end Dispatch;
end Discord.Commands;
