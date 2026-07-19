with Ada.Strings.Fixed;
with Discord.Errors;

package body Discord.Types.Permissions is
   function Parse (Value : String) return Permission_Set is
      Result : Permission_Set := 0;
   begin
      if Value'Length = 0 then
         raise Discord.Errors.Decode_Error with "empty permission set";
      end if;

      for Character of Value loop
         if Character not in '0' .. '9' then
            raise Discord.Errors.Decode_Error with
              "invalid permission set: " & Value;
         end if;

         declare
            Digit : constant Permission_Set :=
              Standard.Character'Pos (Character)
              - Standard.Character'Pos ('0');
         begin
            if Result > (Permission_Set'Last - Digit) / 10 then
               raise Discord.Errors.Decode_Error with
                 "permission set is outside unsigned 64-bit range";
            end if;

            Result := Result * 10 + Digit;
         end;
      end loop;

      return Result;
   end Parse;

   function Image (Value : Permission_Set) return String is
     (Ada.Strings.Fixed.Trim
        (Permission_Set'Image (Value), Ada.Strings.Both));

   function Contains
     (Set        : Permission_Set;
      Permission : Permission_Set)
      return Boolean
   is
     ((Set and Permission) = Permission);
end Discord.Types.Permissions;
