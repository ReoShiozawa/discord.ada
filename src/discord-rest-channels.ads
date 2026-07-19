with Discord.Models.Channels;
with Discord.Types.Snowflakes;

package Discord.REST.Channels is
   type Channel_Result (Success : Boolean := False) is record
      case Success is
         when True =>
            Item : Discord.Models.Channels.Channel;
         when False =>
            Error : Discord.REST.Error_Info;
      end case;
   end record;

   function Get_Channel
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake)
      return Channel_Result;
end Discord.REST.Channels;
