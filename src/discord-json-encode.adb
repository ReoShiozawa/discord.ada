with Ada.Strings.Unbounded;

package body Discord.JSON.Encode is
   procedure Set
     (Object : in out Discord.JSON.Value;
      Name   : String;
      Item   : Discord.Types.Snowflakes.Snowflake)
   is
   begin
      Discord.JSON.Set_Field
        (Object, Name, Discord.Types.Snowflakes.Image (Item));
   end Set;

   procedure Set
     (Object : in out Discord.JSON.Value;
      Name   : String;
      Item   : Discord.Types.Optional.Optional_String)
   is
      use type Discord.Types.Optional.Optional_State;
   begin
      case Item.State is
         when Discord.Types.Optional.Missing =>
            null;
         when Discord.Types.Optional.Null_Value =>
            Discord.JSON.Set_Field
              (Object, Name, Discord.JSON.Null_Value);
         when Discord.Types.Optional.Present =>
            Discord.JSON.Set_Field
              (Object,
               Name,
               Ada.Strings.Unbounded.To_String (Item.Value));
      end case;
   end Set;

   procedure Set
     (Object : in out Discord.JSON.Value;
      Name   : String;
      Item   : Discord.Types.Optional.Optional_Boolean)
   is
      use type Discord.Types.Optional.Optional_State;
   begin
      case Item.State is
         when Discord.Types.Optional.Missing =>
            null;
         when Discord.Types.Optional.Null_Value =>
            Discord.JSON.Set_Field
              (Object, Name, Discord.JSON.Null_Value);
         when Discord.Types.Optional.Present =>
            Discord.JSON.Set_Field (Object, Name, Item.Value);
      end case;
   end Set;

   procedure Set
     (Object : in out Discord.JSON.Value;
      Name   : String;
      Item   : Discord.Types.Optional.Optional_Integer)
   is
      use type Discord.Types.Optional.Optional_State;
   begin
      case Item.State is
         when Discord.Types.Optional.Missing =>
            null;
         when Discord.Types.Optional.Null_Value =>
            Discord.JSON.Set_Field
              (Object, Name, Discord.JSON.Null_Value);
         when Discord.Types.Optional.Present =>
            Discord.JSON.Set_Field (Object, Name, Item.Value);
      end case;
   end Set;
end Discord.JSON.Encode;
