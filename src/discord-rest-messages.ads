with Ada.Containers.Vectors;
with Discord.Models.Messages;
with Discord.Types.Snowflakes;

package Discord.REST.Messages is
   use type Discord.Models.Messages.Message;

   type Message_Result (Success : Boolean := False) is record
      case Success is
         when True =>
            Item : Discord.Models.Messages.Message;
         when False =>
            Error : Discord.REST.Error_Info;
      end case;
   end record;

   package Message_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Discord.Models.Messages.Message);

   type Message_List_Result (Success : Boolean := False) is record
      case Success is
         when True =>
            Items : Message_Vectors.Vector;
         when False =>
            Error : Discord.REST.Error_Info;
      end case;
   end record;

   function Create_Message
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Content    : String;
      TTS        : Boolean := False)
      return Message_Result;

   function Edit_Message
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Message_Id : Discord.Types.Snowflakes.Snowflake;
      Content    : String)
      return Message_Result;

   function Delete_Message
     (This         : in out Discord.REST.Client;
      Channel_Id   : Discord.Types.Snowflakes.Snowflake;
      Message_Id   : Discord.Types.Snowflakes.Snowflake;
      Audit_Reason : String := "")
      return Discord.REST.Result;

   function Get_Channel_Messages
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Limit      : Positive := 50)
      return Message_List_Result;

   function Create_Reaction
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Message_Id : Discord.Types.Snowflakes.Snowflake;
      Emoji      : String)
      return Discord.REST.Result;

   function Delete_Own_Reaction
     (This       : in out Discord.REST.Client;
      Channel_Id : Discord.Types.Snowflakes.Snowflake;
      Message_Id : Discord.Types.Snowflakes.Snowflake;
      Emoji      : String)
      return Discord.REST.Result;
end Discord.REST.Messages;
