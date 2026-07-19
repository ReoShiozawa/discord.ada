with Ada.Exceptions;
with Ada.Strings.Fixed;
with Discord.Errors;
with Discord.REST.Routes;

package body Discord.REST is
   procedure Configure
     (This       : in out Client;
      HTTP       : not null Transport_Access;
      Token      : String;
      User_Agent : String;
      Base_URL   : String := Default_API_Base_URL)
   is
      use Ada.Strings.Unbounded;
   begin
      if Token'Length = 0 then
         raise Discord.Errors.Configuration_Error with
           "Discord bot token must not be empty";
      elsif User_Agent'Length = 0 then
         raise Discord.Errors.Configuration_Error with
           "Discord User-Agent must not be empty";
      end if;

      This.HTTP := HTTP;
      This.Token := To_Unbounded_String (Token);
      This.User_Agent := To_Unbounded_String (User_Agent);
      This.Base_URL := To_Unbounded_String (Base_URL);
   end Configure;

   function Error_From
     (Response : Discord.Transport.HTTP.Response)
      return Error_Info
   is
      use Ada.Strings.Unbounded;
      use type Discord.JSON.Value_Kind;
      Result : Error_Info;
   begin
      Result.Status := Response.Status;
      if Response.Status = 401 then
         Result.Kind := Authentication_Failed;
      elsif Response.Status = 403 then
         Result.Kind := Permission_Denied;
      elsif Response.Status = 404 then
         Result.Kind := Resource_Not_Found;
      elsif Response.Status = 429 then
         Result.Kind := Rate_Limited;
      elsif Response.Status in 400 .. 499 then
         Result.Kind := Client_Failure;
      elsif Response.Status in 500 .. 599 then
         Result.Kind := Server_Failure;
      else
         Result.Kind := Invalid_Response;
      end if;

      if Response.Status = 429 then
         Result.Retry_After := Discord.Rate_Limits.Retry_After (Response);
      end if;

      if Length (Response.Content) > 0 then
         begin
            declare
               Data : constant Discord.JSON.Value :=
                 Discord.JSON.Parse (To_String (Response.Content));
            begin
               if Discord.JSON.Kind (Data) = Discord.JSON.Object_Kind then
                  if Discord.JSON.Has_Field (Data, "code")
                    and then Discord.JSON.Kind
                      (Discord.JSON.Field (Data, "code"))
                        = Discord.JSON.Integer_Kind
                  then
                     Result.Discord_Code :=
                       Discord.JSON.As_Long_Long_Integer
                         (Discord.JSON.Field (Data, "code"));
                  end if;

                  if Discord.JSON.Has_Field (Data, "message")
                    and then Discord.JSON.Kind
                      (Discord.JSON.Field (Data, "message"))
                        = Discord.JSON.String_Kind
                  then
                     Result.Message :=
                       To_Unbounded_String
                         (Discord.JSON.As_String
                            (Discord.JSON.Field (Data, "message")));
                  end if;
               end if;
            end;
         exception
            when others =>
               Result.Message :=
                 To_Unbounded_String ("non-JSON Discord error response");
         end;
      end if;

      return Result;
   end Error_From;

   function Perform
     (This          : in out Client;
      Method        : Discord.Transport.HTTP.Method;
      Path          : String;
      Payload       : String := "";
      Authenticated : Boolean := True;
      Audit_Reason  : String := "")
      return Result
   is
      use Ada.Strings.Unbounded;

      Route_Key : constant String :=
        Discord.REST.Routes.Normalize (Method, Path);
      Request : Discord.Transport.HTTP.Request;
      Response : Discord.Transport.HTTP.Response;
      Attempts : Natural := 0;
   begin
      if This.HTTP = null then
         raise Discord.Errors.Configuration_Error with
           "REST client is not configured";
      end if;

      Request.Request_Method := Method;
      Request.URL :=
        To_Unbounded_String
          (Discord.REST.Routes.API_URL
             (To_String (This.Base_URL), Path));
      Request.Payload := To_Unbounded_String (Payload);

      Discord.Transport.HTTP.Set_Header
        (Request.Headers, "User-Agent", To_String (This.User_Agent));
      Discord.Transport.HTTP.Set_Header
        (Request.Headers, "Accept", "application/json");

      if Payload'Length > 0 then
         Discord.Transport.HTTP.Set_Header
           (Request.Headers, "Content-Type", "application/json");
      end if;

      if Authenticated then
         Discord.Transport.HTTP.Set_Header
           (Request.Headers,
            "Authorization",
            "Bot " & To_String (This.Token));
      end if;

      if Audit_Reason'Length > 0 then
         Discord.Transport.HTTP.Set_Header
           (Request.Headers,
            "X-Audit-Log-Reason",
            Discord.REST.Routes.Percent_Encode (Audit_Reason));
      end if;

      This.Gate.Acquire;
      begin
         loop
            declare
               Wait_For : constant Duration :=
                 This.Limits.Delay_Before (Route_Key);
            begin
               if Wait_For > 0.0 then
                  delay Wait_For;
               end if;
            end;

            Response := This.HTTP.Execute (Request);
            This.Limits.Observe (Route_Key, Response);

            exit when Response.Status /= 429 or else Attempts >= 3;

            Attempts := Attempts + 1;
            delay Discord.Rate_Limits.Retry_After (Response);
         end loop;

         This.Gate.Release;
      exception
         when Error : others =>
            This.Gate.Release;
            return
              (Success => False,
               Error   =>
                 (Kind         => Transport_Failure,
                  Status       => 0,
                  Discord_Code => 0,
                  Message      =>
                    To_Unbounded_String
                      ("HTTP transport failed: "
                       & Ada.Exceptions.Exception_Name (Error)),
                  Retry_After  => 0.0));
      end;

      if Response.Status in 200 .. 299 then
         return (Success => True, Response => Response);
      end if;

      return (Success => False, Error => Error_From (Response));
   end Perform;

   function Mask_Token
     (Text  : String;
      Token : String)
      return String
   is
      Position : Natural;
   begin
      if Token'Length = 0 then
         return Text;
      end if;

      Position := Ada.Strings.Fixed.Index (Text, Token);
      if Position = 0 then
         return Text;
      end if;

      return
        Mask_Token
          (Text (Text'First .. Position - 1)
           & "[REDACTED]"
           & Text (Position + Token'Length .. Text'Last),
           Token);
   end Mask_Token;

   function Invalid_Response_Error
     (Message : String)
      return Error_Info
   is
   begin
      return
        (Kind         => Invalid_Response,
         Status       => 0,
         Discord_Code => 0,
         Message      =>
           Ada.Strings.Unbounded.To_Unbounded_String (Message),
         Retry_After  => 0.0);
   end Invalid_Response_Error;
end Discord.REST;
