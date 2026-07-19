with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Discord.JSON;
with Discord.REST.Routes;
with Discord.Transport.HTTP;

package body Discord.REST.Messages is
   use type Discord.JSON.Value_Kind;

   function Message_Path
     (Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Message_Id : Discord.Types.Snowflakes.Snowflake)
      return String
   is
     ("/channels/"
      & Discord.REST.Routes.Snowflake_Path (Channel_Id)
      & "/messages/"
      & Discord.REST.Routes.Snowflake_Path (Message_Id));

   function Decode_Message
     (Result  : Discord.REST.Result;
      Context : String)
      return Message_Result
   is
   begin
      if not Result.Success then
         return (Success => False, Error => Result.Error);
      end if;

      return
        (Success => True,
         Item    =>
           Discord.Models.Messages.Decode
             (Ada.Strings.Unbounded.To_String (Result.Response.Content)));
   exception
      when Error : others =>
         return
           (Success => False,
            Error   =>
              Discord.REST.Invalid_Response_Error
                ("could not decode " & Context & ": "
                 & Ada.Exceptions.Exception_Name (Error)));
   end Decode_Message;

   function Create_Message
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Content    : String;
      TTS        : Boolean := False)
      return Message_Result
   is
      Payload : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field (Payload, "content", Content);
      Discord.JSON.Set_Field (Payload, "tts", TTS);

      return
        Decode_Message
          (Discord.REST.Perform
             (This,
              Discord.Transport.HTTP.HTTP_Post,
              "/channels/"
              & Discord.REST.Routes.Snowflake_Path (Channel_Id)
              & "/messages",
              Discord.JSON.Serialize (Payload)),
           "created message");
   end Create_Message;

   function Edit_Message
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Message_Id : Discord.Types.Snowflakes.Snowflake;
      Content    : String)
      return Message_Result
   is
      Payload : Discord.JSON.Value := Discord.JSON.Create_Object;
   begin
      Discord.JSON.Set_Field (Payload, "content", Content);

      return
        Decode_Message
          (Discord.REST.Perform
             (This,
              Discord.Transport.HTTP.HTTP_Patch,
              Message_Path (Channel_Id, Message_Id),
              Discord.JSON.Serialize (Payload)),
           "edited message");
   end Edit_Message;

   function Delete_Message
     (This         : in out Discord.REST.Client;
      Channel_Id   : Discord.Types.Snowflakes.Snowflake;
      Message_Id   : Discord.Types.Snowflakes.Snowflake;
      Audit_Reason : String := "")
      return Discord.REST.Result
   is
   begin
      return
        Discord.REST.Perform
          (This,
           Discord.Transport.HTTP.HTTP_Delete,
           Message_Path (Channel_Id, Message_Id),
           Audit_Reason => Audit_Reason);
   end Delete_Message;

   function Get_Channel_Messages
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Limit      : Positive := 50)
      return Message_List_Result
   is
      Effective_Limit : constant Positive := Positive'Min (Limit, 100);
      Result : constant Discord.REST.Result :=
        Discord.REST.Perform
          (This,
           Discord.Transport.HTTP.HTTP_Get,
           "/channels/"
           & Discord.REST.Routes.Snowflake_Path (Channel_Id)
           & "/messages?limit="
           & Ada.Strings.Fixed.Trim
             (Positive'Image (Effective_Limit), Ada.Strings.Both));
      Items : Message_Vectors.Vector;
   begin
      if not Result.Success then
         return (Success => False, Error => Result.Error);
      end if;

      declare
         Data : constant Discord.JSON.Value :=
           Discord.JSON.Parse
             (Ada.Strings.Unbounded.To_String (Result.Response.Content));
      begin
         if Discord.JSON.Kind (Data) /= Discord.JSON.Array_Kind then
            return
              (Success => False,
               Error   =>
                 Discord.REST.Invalid_Response_Error
                   ("channel messages response is not an array"));
         end if;

         for Index in 1 .. Discord.JSON.Length (Data) loop
            Items.Append
              (Discord.Models.Messages.Decode
                 (Discord.JSON.Element (Data, Index),
                  "$[" & Positive'Image (Index) & "]"));
         end loop;
      end;

      return (Success => True, Items => Items);
   exception
      when Error : others =>
         return
           (Success => False,
            Error   =>
              Discord.REST.Invalid_Response_Error
                ("could not decode channel messages: "
                 & Ada.Exceptions.Exception_Name (Error)));
   end Get_Channel_Messages;

   function Reaction_Path
     (Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Message_Id : Discord.Types.Snowflakes.Snowflake;
      Emoji      : String)
      return String
   is
     (Message_Path (Channel_Id, Message_Id)
      & "/reactions/"
      & Discord.REST.Routes.Percent_Encode (Emoji)
      & "/@me");

   function Create_Reaction
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Message_Id : Discord.Types.Snowflakes.Snowflake;
      Emoji      : String)
      return Discord.REST.Result
   is
   begin
      return
        Discord.REST.Perform
          (This,
           Discord.Transport.HTTP.HTTP_Put,
           Reaction_Path (Channel_Id, Message_Id, Emoji));
   end Create_Reaction;

   function Delete_Own_Reaction
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Message_Id : Discord.Types.Snowflakes.Snowflake;
      Emoji      : String)
      return Discord.REST.Result
   is
   begin
      return
        Discord.REST.Perform
          (This,
           Discord.Transport.HTTP.HTTP_Delete,
           Reaction_Path (Channel_Id, Message_Id, Emoji));
   end Delete_Own_Reaction;
end Discord.REST.Messages;
