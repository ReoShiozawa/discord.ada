with Ada.Strings.Unbounded;
with Ada.Text_IO;

package body Minimal_Bot_Handlers is
   procedure On_Message
     (Event_Name : String;
      Item       : Discord.Models.Messages.Message)
   is
      pragma Unreferenced (Event_Name);
   begin
      Ada.Text_IO.Put_Line
        (Ada.Strings.Unbounded.To_String (Item.Author.Username)
         & ": "
         & Ada.Strings.Unbounded.To_String (Item.Content));
   end On_Message;
end Minimal_Bot_Handlers;
