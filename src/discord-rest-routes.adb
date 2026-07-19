with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;

package body Discord.REST.Routes is
   function Method_Image
     (Method : Discord.Transport.HTTP.Method)
      return String
   is
   begin
      case Method is
         when Discord.Transport.HTTP.HTTP_Get =>
            return "GET";
         when Discord.Transport.HTTP.HTTP_Post =>
            return "POST";
         when Discord.Transport.HTTP.HTTP_Put =>
            return "PUT";
         when Discord.Transport.HTTP.HTTP_Patch =>
            return "PATCH";
         when Discord.Transport.HTTP.HTTP_Delete =>
            return "DELETE";
      end case;
   end Method_Image;

   function Is_Digits (Value : String) return Boolean is
   begin
      if Value'Length = 0 then
         return False;
      end if;

      for Character of Value loop
         if Character not in '0' .. '9' then
            return False;
         end if;
      end loop;

      return True;
   end Is_Digits;

   function Normalize
     (Method : Discord.Transport.HTTP.Method;
      Path   : String)
      return String
   is
      use Ada.Strings.Unbounded;

      Query : constant Natural := Ada.Strings.Fixed.Index (Path, "?");
      Last  : constant Natural :=
        (if Query = 0 then Path'Last else Query - 1);
      Normalized : Unbounded_String;
      Major      : Unbounded_String;
      Previous   : Unbounded_String;
      Position   : Natural := Path'First;
      Webhook_Token_Next : Boolean := False;
      Interaction_Token_Next : Boolean := False;
   begin
      while Position <= Last loop
         while Position <= Last and then Path (Position) = '/' loop
            Position := Position + 1;
         end loop;

         exit when Position > Last;

         declare
            Segment_First : constant Natural := Position;
            Segment_Last  : Natural := Position;
         begin
            while Segment_Last < Last
              and then Path (Segment_Last + 1) /= '/'
            loop
               Segment_Last := Segment_Last + 1;
            end loop;

            declare
               Segment     : constant String :=
                 Path (Segment_First .. Segment_Last);
               Prior       : constant String := To_String (Previous);
               Replacement : Unbounded_String :=
                 To_Unbounded_String (Segment);
            begin
               if Interaction_Token_Next then
                  Replacement := To_Unbounded_String ("{interaction_token}");
                  Interaction_Token_Next := False;
               elsif Webhook_Token_Next then
                  Replacement := To_Unbounded_String ("{webhook_token}");
                  Append (Major, ":token=" & Segment);
                  Webhook_Token_Next := False;
               elsif Prior = "channels" and then Is_Digits (Segment) then
                  Replacement := To_Unbounded_String ("{channel_id}");
                  Major := To_Unbounded_String ("channel=" & Segment);
               elsif Prior = "guilds" and then Is_Digits (Segment) then
                  Replacement := To_Unbounded_String ("{guild_id}");
                  Major := To_Unbounded_String ("guild=" & Segment);
               elsif Prior = "webhooks" and then Is_Digits (Segment) then
                  Replacement := To_Unbounded_String ("{webhook_id}");
                  Major := To_Unbounded_String ("webhook=" & Segment);
                  Webhook_Token_Next := True;
               elsif Prior = "interactions" and then Is_Digits (Segment) then
                  Replacement := To_Unbounded_String ("{interaction_id}");
                  Interaction_Token_Next := True;
               elsif Is_Digits (Segment) then
                  Replacement := To_Unbounded_String ("{id}");
               end if;

               Append (Normalized, "/" & To_String (Replacement));
               Previous := To_Unbounded_String (Segment);
            end;

            Position := Segment_Last + 1;
         end;
      end loop;

      return
        Method_Image (Method) & ":" & To_String (Normalized)
        & (if Length (Major) = 0 then "" else ":" & To_String (Major));
   end Normalize;

   function API_URL
     (Base_URL : String;
      Path     : String)
      return String
   is
   begin
      if Base_URL'Length = 0 then
         return Path;
      elsif Base_URL (Base_URL'Last) = '/'
        and then Path'Length > 0
        and then Path (Path'First) = '/'
      then
         return Base_URL & Path (Path'First + 1 .. Path'Last);
      elsif Base_URL (Base_URL'Last) /= '/'
        and then (Path'Length = 0 or else Path (Path'First) /= '/')
      then
         return Base_URL & "/" & Path;
      else
         return Base_URL & Path;
      end if;
   end API_URL;

   function Snowflake_Path
     (Value : Discord.Types.Snowflakes.Snowflake)
      return String
   is
     (Discord.Types.Snowflakes.Image (Value));

   function Percent_Encode (Value : String) return String is
      use Ada.Strings.Unbounded;

      Hex : constant String := "0123456789ABCDEF";
      Result : Unbounded_String;
   begin
      for Character of Value loop
         if Character in 'A' .. 'Z'
           or else Character in 'a' .. 'z'
           or else Character in '0' .. '9'
           or else Character in '-' | '.' | '_' | '~'
         then
            Append (Result, Character);
         else
            declare
               Code : constant Natural :=
                 Standard.Character'Pos (Character);
            begin
               Append (Result, '%');
               Append (Result, Hex (Code / 16 + 1));
               Append (Result, Hex (Code mod 16 + 1));
            end;
         end if;
      end loop;

      return To_String (Result);
   end Percent_Encode;
end Discord.REST.Routes;
