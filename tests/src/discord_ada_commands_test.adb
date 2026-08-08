with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Discord.Commands;
with Discord.Interactions;
with Discord.JSON;
with Discord.Models.Interactions;
with Discord.REST;
with Discord.REST.Messages;
with Discord.Transport.HTTP;
with Discord.Transport.HTTP.Mock;
with Discord.Types.Snowflakes;

package body Discord_Ada_Commands_Test is
   HTTP : aliased Discord.Transport.HTTP.Mock.Transport;

   protected Observed is
      procedure Reset;
      procedure Note (Text : String);
      function Count return Natural;
      function Text return String;
   private
      Calls : Natural := 0;
      Last  : Ada.Strings.Unbounded.Unbounded_String;
   end Observed;

   protected body Observed is
      procedure Reset is
      begin
         Calls := 0;
         Last := Ada.Strings.Unbounded.Null_Unbounded_String;
      end Reset;

      procedure Note (Text : String) is
      begin
         Calls := Calls + 1;
         Last := Ada.Strings.Unbounded.To_Unbounded_String (Text);
      end Note;

      function Count return Natural is (Calls);
      function Text return String is (Ada.Strings.Unbounded.To_String (Last));
   end Observed;

   function Response
     (Status  : Natural;
      Content : String := "")
      return Discord.Transport.HTTP.Response
   is
     (Status  => Status,
      Content => Ada.Strings.Unbounded.To_Unbounded_String (Content),
      Headers => <>);

   function Interaction return Discord.Models.Interactions.Interaction is
     (Discord.Models.Interactions.Decode
        ("{""id"":""2000"",""application_id"":""3000"","
         & """type"":2,""token"":""interaction-token"","
         & """data"":{""id"":""4000"",""name"":""ping"",""type"":1,"
         & """options"":[{""type"":2,""name"":""admin"",""options"":["
         & "{""type"":1,""name"":""echo"",""options"":["
         & "{""type"":3,""name"":""text"",""value"":""hello""},"
         & "{""type"":4,""name"":""count"",""value"":3},"
         & "{""type"":5,""name"":""loud"",""value"":true}]}]}]}}"));

   function Component_Event return Discord.Models.Interactions.Interaction is
     (Discord.Models.Interactions.Decode
        ("{""id"":""2100"",""application_id"":""3000"","
         & """type"":3,""token"":""component-token"","
         & """data"":{""component_type"":3,""custom_id"":""settings"","
         & """values"":[""dark""]}}"));

   function Modal_Event return Discord.Models.Interactions.Interaction is
     (Discord.Models.Interactions.Decode
        ("{""id"":""2200"",""application_id"":""3000"","
         & """type"":5,""token"":""modal-token"","
         & """data"":{""custom_id"":""feedback"",""components"":["
         & "{""type"":1,""components"":[{""type"":4,"
         & """custom_id"":""comment"",""value"":""looks good""}]}]}}"));

   function Autocomplete_Event
      return Discord.Models.Interactions.Interaction
   is
     (Discord.Models.Interactions.Decode
        ("{""id"":""2300"",""application_id"":""3000"","
         & """type"":4,""token"":""autocomplete-token"","
         & """data"":{""name"":""search"",""type"":1,""options"":["
         & "{""type"":3,""name"":""query"",""value"":""ad"","
         & """focused"":true}]}}"));

   procedure Handle_Ping
     (API         : in out Discord.REST.Client;
      Item        : Discord.Models.Interactions.Interaction;
      Arguments   : Discord.Commands.Invocation)
   is
      use type Discord.Commands.Argument_State;
      Text : constant Discord.Commands.String_Argument :=
        Discord.Commands.String_Argument_Of (Arguments, "text");
      Result : Discord.REST.Result;
   begin
      if Text.State = Discord.Commands.Argument_Present then
         Observed.Note (Ada.Strings.Unbounded.To_String (Text.Value));
         Result :=
           Discord.Interactions.Reply
             (API, Item, "pong " & Ada.Strings.Unbounded.To_String (Text.Value));
      else
         Result := Discord.Interactions.Reply_Invalid_Arguments (API, Item);
      end if;
      if not Result.Success then
         raise Program_Error with "mock interaction callback failed";
      end if;
   end Handle_Ping;

   procedure Handle_Component
     (API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction;
      Item        : Discord.Interactions.Component)
   is
      Values : constant Discord.JSON.Value :=
        Discord.Interactions.Selected_Values (Item);
      Result : Discord.REST.Result;
   begin
      if Discord.Interactions.Component_Type (Item) = 3
        and then Discord.JSON.Length (Values) = 1
      then
         Observed.Note (Discord.JSON.As_String (Discord.JSON.Element (Values, 1)));
         Result := Discord.Interactions.Reply (API, Interaction, "saved");
      else
         Result := Discord.Interactions.Reply_Invalid_Arguments (API, Interaction);
      end if;
      if not Result.Success then
         raise Program_Error with "mock component callback failed";
      end if;
   end Handle_Component;

   procedure Handle_Modal
     (API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction;
      Item        : Discord.Interactions.Modal_Submission)
   is
      use type Discord.Interactions.Input_State;
      Input : constant Discord.Interactions.Text_Input :=
        Discord.Interactions.Text_Input_Of (Item, "comment");
      Result : Discord.REST.Result;
   begin
      if Input.State = Discord.Interactions.Input_Present then
         Observed.Note (Ada.Strings.Unbounded.To_String (Input.Value));
         Result := Discord.Interactions.Reply (API, Interaction, "thanks");
      else
         Result := Discord.Interactions.Reply_Invalid_Arguments (API, Interaction);
      end if;
      if not Result.Success then
         raise Program_Error with "mock modal callback failed";
      end if;
   end Handle_Modal;

   procedure Handle_Autocomplete
     (API         : in out Discord.REST.Client;
      Interaction : Discord.Models.Interactions.Interaction;
      Item        : Discord.Interactions.Autocomplete_Request)
   is
      Choices : Discord.JSON.Value := Discord.JSON.Create_Array;
      Choice  : Discord.JSON.Value := Discord.JSON.Create_Object;
      Result  : Discord.REST.Result;
   begin
      if Discord.Interactions.Focused_Name (Item) = "query"
        and then Discord.JSON.As_String
          (Discord.Interactions.Focused_Value (Item)) = "ad"
      then
         Discord.JSON.Set_Field (Choice, "name", "Ada");
         Discord.JSON.Set_Field (Choice, "value", "ada");
         Discord.JSON.Append (Choices, Choice);
         Result := Discord.Interactions.Autocomplete (API, Interaction, Choices);
      else
         raise Program_Error with "autocomplete request was decoded incorrectly";
      end if;
      if not Result.Success then
         raise Program_Error with "mock autocomplete callback failed";
      end if;
   end Handle_Autocomplete;

   Message_JSON : constant String :=
     "{""id"":""5000"",""channel_id"":""123"",""author"":{"
     & """id"":""1"",""username"":""bot"",""discriminator"":""0"","
     & """global_name"":null,""avatar"":null},""content"":""done"","
     & """timestamp"":""2026-07-20T00:00:00Z"",""edited_timestamp"":null,"
     & """tts"":false,""mention_everyone"":false,""pinned"":false,""type"":0}";

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Discord_Ada Phase 9 commands and interactions");
   end Name;

   overriding procedure Run_Test (T : in out Test) is
      pragma Unreferenced (T);
      use AUnit.Assertions;
      use type Discord.Commands.Argument_State;
      use type Discord.Commands.Command_Kind;
      use type Discord.JSON.Value_Kind;
      use type Discord.Transport.HTTP.Method;

      Ping     : Discord.Commands.Definition :=
        Discord.Commands.Chat_Input_Command ("ping", "Reply with pong");
      Router        : Discord.Commands.Router;
      Component_Map : Discord.Interactions.Component_Router;
      Modal_Map     : Discord.Interactions.Modal_Router;
      Autocomplete_Map : Discord.Interactions.Autocomplete_Router;
      API           : Discord.REST.Client;
      Event         : constant Discord.Models.Interactions.Interaction := Interaction;
      Component     : constant Discord.Models.Interactions.Interaction :=
        Component_Event;
      Modal         : constant Discord.Models.Interactions.Interaction := Modal_Event;
      Autocomplete_Event_Data : constant Discord.Models.Interactions.Interaction :=
        Autocomplete_Event;
      Arguments : constant Discord.Commands.Invocation :=
        Discord.Commands.Decode (Event);
      Registered : Discord.REST.JSON_Result;
      Callback   : Discord.REST.Result;
      Edited     : Discord.REST.Messages.Message_Result;
   begin
      Discord.Commands.Add_Option
        (Ping,
         Discord.Commands.Group_Option
           ("admin",
            "Administration commands",
            [Discord.Commands.Subcommand_Option
               ("echo",
                "Echo text",
                [Discord.Commands.Value_Option
                   ("text", "Text to echo", Discord.Commands.String_Option,
                    Required => True)])]));

      declare
         Data : constant Discord.JSON.Value := Discord.Commands.Encode (Ping);
         Options : constant Discord.JSON.Value := Discord.JSON.Field (Data, "options");
      begin
         Assert
           (Discord.JSON.As_String (Discord.JSON.Field (Data, "name")) = "ping"
            and then Discord.JSON.As_Integer (Discord.JSON.Field (Data, "type")) = 1,
            "chat input command must encode its name and type");
         Assert
           (Discord.JSON.Length (Options) = 1
            and then Discord.JSON.Kind (Discord.JSON.Element (Options, 1))
              = Discord.JSON.Object_Kind,
            "command groups and nested options must encode as JSON objects");
      end;

      Assert
        (Discord.Commands.Name (Arguments) = "ping"
         and then Discord.Commands.Kind (Arguments) = Discord.Commands.Chat_Input,
         "interaction command metadata must decode");
      Assert
        (Discord.Commands.String_Argument_Of (Arguments, "text").State
           = Discord.Commands.Argument_Present
         and then Ada.Strings.Unbounded.To_String
           (Discord.Commands.String_Argument_Of (Arguments, "text").Value)
             = "hello",
         "nested string arguments must decode");
      Assert
        (Discord.Commands.Integer_Argument_Of (Arguments, "count").Value = 3
         and then Discord.Commands.Boolean_Argument_Of (Arguments, "loud").Value,
         "integer and boolean arguments must decode");
      Assert
        (Discord.Commands.String_Argument_Of (Arguments, "count").State
           = Discord.Commands.Argument_Invalid
         and then Discord.Commands.Integer_Argument_Of (Arguments, "missing").State
           = Discord.Commands.Argument_Missing,
         "argument type errors and absent arguments must be distinguishable");

      HTTP.Clear;
      Discord.REST.Configure
        (API,
         HTTP       => HTTP'Access,
         Token      => "test-token",
         User_Agent => "Discord_Ada/tests",
         Base_URL   => "https://example.invalid/api/v10");
      HTTP.Enqueue (Response (200, "[]"));
      Registered :=
        Discord.Commands.Register_Guild
          (API,
           Discord.Types.Snowflakes.Parse ("3000"),
           Discord.Types.Snowflakes.Parse ("4000"),
           [Ping]);
      Assert
        (Registered.Success
         and then Discord.Transport.HTTP.Mock.Recorded_Request (HTTP, 1)
           .Request_Method
           = Discord.Transport.HTTP.HTTP_Put,
         "guild command registration must issue a PUT request");
      Assert
        (Ada.Strings.Fixed.Index
           (Ada.Strings.Unbounded.To_String
              (Discord.Transport.HTTP.Mock.Recorded_Request (HTTP, 1).Payload),
            """ping""") > 0,
         "registered command payload must contain the command declaration");

      Discord.Commands.Register (Router, "ping", Handle_Ping'Access);
      Observed.Reset;
      HTTP.Enqueue (Response (204));
      Assert
        (Discord.Commands.Dispatch (Router, API, Event)
         and then Observed.Count = 1 and then Observed.Text = "hello",
         "registered router handlers must receive typed invocations");
      Assert
        (Ada.Strings.Fixed.Index
           (Ada.Strings.Unbounded.To_String
              (Discord.Transport.HTTP.Mock.Recorded_Request (HTTP, 2).URL),
            "/interactions/2000/interaction-token/callback") > 0,
         "router reply must use the interaction callback endpoint");

      HTTP.Enqueue (Response (204));
      Callback := Discord.Interactions.Defer (API, Event, Ephemeral => True);
      Assert (Callback.Success, "deferred interaction response must succeed");
      Assert
        (Ada.Strings.Fixed.Index
           (Ada.Strings.Unbounded.To_String
              (Discord.Transport.HTTP.Mock.Recorded_Request (HTTP, 3).Payload),
            """type"":5") > 0,
         "deferred response must use interaction callback type 5");

      HTTP.Enqueue (Response (200, Message_JSON));
      Edited := Discord.Interactions.Edit_Original (API, Event, "finished");
      Assert
        (Edited.Success
         and then Ada.Strings.Fixed.Index
           (Ada.Strings.Unbounded.To_String
              (Discord.Transport.HTTP.Mock.Recorded_Request (HTTP, 4).URL),
            "/messages/@original") > 0,
         "a deferred response must be editable through the original webhook");

      Discord.Interactions.Register
        (Component_Map, "settings", Handle_Component'Access);
      Observed.Reset;
      HTTP.Enqueue (Response (204));
      Assert
        (Discord.Interactions.Dispatch (Component_Map, API, Component)
         and then Observed.Count = 1 and then Observed.Text = "dark",
         "component router must decode custom IDs and select values");
      Assert
        (Ada.Strings.Fixed.Index
           (Ada.Strings.Unbounded.To_String
              (Discord.Transport.HTTP.Mock.Recorded_Request (HTTP, 5).URL),
            "/interactions/2100/component-token/callback") > 0,
         "component handlers must use their interaction callback endpoint");

      Discord.Interactions.Register (Modal_Map, "feedback", Handle_Modal'Access);
      Observed.Reset;
      HTTP.Enqueue (Response (204));
      Assert
        (Discord.Interactions.Dispatch (Modal_Map, API, Modal)
         and then Observed.Count = 1 and then Observed.Text = "looks good",
         "modal router must decode nested text input values");
      Assert
        (Discord.JSON.As_Integer
           (Discord.JSON.Field
              (Discord.Interactions.Update_Message_Response ("updated"), "type"))
           = 7,
         "component message updates must use interaction callback type 7");

      Discord.Interactions.Register
        (Autocomplete_Map, "search", Handle_Autocomplete'Access);
      HTTP.Enqueue (Response (204));
      Assert
        (Discord.Interactions.Dispatch
           (Autocomplete_Map, API, Autocomplete_Event_Data),
         "autocomplete router must dispatch by command name");
      Assert
        (Ada.Strings.Fixed.Index
           (Ada.Strings.Unbounded.To_String
              (Discord.Transport.HTTP.Mock.Recorded_Request (HTTP, 7).Payload),
            """type"":8") > 0,
         "autocomplete handlers must use interaction callback type 8");

      declare
         Row : constant Discord.JSON.Value :=
           Discord.Interactions.Action_Row
             ([Discord.Interactions.Button ("save", "Save"),
               Discord.Interactions.String_Select
                 ("theme",
                  [Discord.Interactions.Select_Option ("Dark", "dark"),
                   Discord.Interactions.Select_Option ("Light", "light")])]);
         Modal_Components : constant Discord.JSON.Value :=
           Discord.Interactions.Action_Row
             ([Discord.Interactions.Text_Input_Component
                ("comment", "Comment", Discord.Interactions.Paragraph)]);
      begin
         Assert
           (Discord.JSON.As_Integer (Discord.JSON.Field (Row, "type")) = 1
            and then Discord.JSON.Length
              (Discord.JSON.Field (Row, "components")) = 2,
            "action row builder must contain the supplied components");
         Assert
           (Discord.JSON.As_Integer
              (Discord.JSON.Field
                 (Discord.Interactions.Modal_Response
                    ("feedback", "Feedback", Modal_Components), "type")) = 9,
            "modal builder must use interaction callback type 9");
      end;
   end Run_Test;
end Discord_Ada_Commands_Test;
