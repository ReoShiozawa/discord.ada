with Ada.Characters.Handling;
package body Discord.Transport.HTTP is
   protected body Cancellation_Token is
      procedure Cancel is
      begin
         Cancelled := True;
      end Cancel;

      function Is_Cancelled return Boolean is
        (Cancelled);
   end Cancellation_Token;

   function Same_Name (Left : String; Right : String) return Boolean is
     (Ada.Characters.Handling.To_Lower (Left)
      = Ada.Characters.Handling.To_Lower (Right));

   procedure Set_Header
     (Headers : in out Header_Vectors.Vector;
      Name    : String;
      Value   : String)
   is
      use Ada.Strings.Unbounded;
   begin
      for Index in Headers.First_Index .. Headers.Last_Index loop
         if Same_Name (To_String (Headers (Index).Name), Name) then
            Headers.Replace_Element
              (Index,
               (Name  => To_Unbounded_String (Name),
                Value => To_Unbounded_String (Value)));
            return;
         end if;
      end loop;

      Headers.Append
        (Header'
           (Name  => To_Unbounded_String (Name),
            Value => To_Unbounded_String (Value)));
   end Set_Header;

   function Has_Header
     (Headers : Header_Vectors.Vector;
      Name    : String)
      return Boolean
   is
      use Ada.Strings.Unbounded;
   begin
      for Item of Headers loop
         if Same_Name (To_String (Item.Name), Name) then
            return True;
         end if;
      end loop;

      return False;
   end Has_Header;

   function Get_Header
     (Headers : Header_Vectors.Vector;
      Name    : String;
      Default : String := "")
      return String
   is
      use Ada.Strings.Unbounded;
   begin
      for Item of Headers loop
         if Same_Name (To_String (Item.Name), Name) then
            return To_String (Item.Value);
         end if;
      end loop;

      return Default;
   end Get_Header;
end Discord.Transport.HTTP;
