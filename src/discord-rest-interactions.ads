with Discord.JSON;
with Discord.REST.Messages;
with Discord.Types.Snowflakes;

package Discord.REST.Interactions is
   function Create_Callback
     (This           : in out Discord.REST.Client;
      Interaction_Id : Discord.Types.Snowflakes.Snowflake;
      Token          : String;
      Response       : Discord.JSON.Value)
      return Discord.REST.Result;

   function Edit_Original_Response
     (This           : in out Discord.REST.Client;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Token          : String;
      Response       : Discord.JSON.Value)
      return Discord.REST.Messages.Message_Result;

   function Create_Followup
     (This           : in out Discord.REST.Client;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Token          : String;
      Response       : Discord.JSON.Value)
      return Discord.REST.Messages.Message_Result;
end Discord.REST.Interactions;
