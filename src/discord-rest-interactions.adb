with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Discord.Models.Messages;
with Discord.REST.Routes;
with Discord.Transport.HTTP;

package body Discord.REST.Interactions is
   function Webhook_Path
     (Application_Id : Discord.Types.Snowflakes.Snowflake;
      Token          : String)
      return String
   is
     ("/webhooks/"
      & Discord.REST.Routes.Snowflake_Path (Application_Id)
      & "/"
      & Discord.REST.Routes.Percent_Encode (Token));

   function Create_Callback
     (This           : in out Discord.REST.Client;
      Interaction_Id : Discord.Types.Snowflakes.Snowflake;
      Token          : String;
      Response       : Discord.JSON.Value)
      return Discord.REST.Result
   is
   begin
      return
        Discord.REST.Perform
          (This,
           Discord.Transport.HTTP.HTTP_Post,
           "/interactions/"
           & Discord.REST.Routes.Snowflake_Path (Interaction_Id)
           & "/"
           & Discord.REST.Routes.Percent_Encode (Token)
           & "/callback",
           Discord.JSON.Serialize (Response),
           Authenticated => False);
   end Create_Callback;

   function Decode_Message
     (Result  : Discord.REST.Result;
      Context : String)
      return Discord.REST.Messages.Message_Result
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

   function Edit_Original_Response
     (This           : in out Discord.REST.Client;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Token          : String;
      Response       : Discord.JSON.Value)
      return Discord.REST.Messages.Message_Result
   is
   begin
      return
        Decode_Message
          (Discord.REST.Perform
             (This,
              Discord.Transport.HTTP.HTTP_Patch,
              Webhook_Path (Application_Id, Token) & "/messages/@original",
              Discord.JSON.Serialize (Response),
              Authenticated => False),
           "original interaction response");
   end Edit_Original_Response;

   function Create_Followup
     (This           : in out Discord.REST.Client;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Token          : String;
      Response       : Discord.JSON.Value)
      return Discord.REST.Messages.Message_Result
   is
   begin
      return
        Decode_Message
          (Discord.REST.Perform
             (This,
              Discord.Transport.HTTP.HTTP_Post,
              Webhook_Path (Application_Id, Token),
              Discord.JSON.Serialize (Response),
              Authenticated => False),
           "followup message");
   end Create_Followup;
end Discord.REST.Interactions;
