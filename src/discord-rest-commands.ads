with Discord.JSON;
with Discord.Types.Snowflakes;

package Discord.REST.Commands is
   function Bulk_Overwrite_Guild_Commands
     (This           : in out Discord.REST.Client;
      Application_Id : Discord.Types.Snowflakes.Snowflake;
      Guild_Id       : Discord.Types.Snowflakes.Snowflake;
      Commands       : Discord.JSON.Value)
      return Discord.REST.JSON_Result;
end Discord.REST.Commands;
