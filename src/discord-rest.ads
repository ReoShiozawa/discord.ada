with Ada.Strings.Unbounded;
with Discord.JSON;
with Discord.Rate_Limits;
with Discord.Transport.HTTP;

package Discord.REST is
   Default_API_Base_URL : constant String := "https://discord.com/api/v10";

   type Error_Kind is
     (Authentication_Failed,
      Permission_Denied,
      Resource_Not_Found,
      Rate_Limited,
      Client_Failure,
      Server_Failure,
      Transport_Failure,
      Invalid_Response);

   type Error_Info is record
      Kind         : Error_Kind := Invalid_Response;
      Status       : Natural := 0;
      Discord_Code : Long_Long_Integer := 0;
      Message      : Ada.Strings.Unbounded.Unbounded_String;
      Retry_After  : Duration := 0.0;
   end record;

   type Result (Success : Boolean := False) is record
      case Success is
         when True =>
            Response : Discord.Transport.HTTP.Response;
         when False =>
            Error : Error_Info;
      end case;
   end record;

   type JSON_Result (Success : Boolean := False) is record
      case Success is
         when True =>
            Item : Discord.JSON.Value;
         when False =>
            Error : Error_Info;
      end case;
   end record;

   type Transport_Access is
     access all Discord.Transport.HTTP.Transport'Class;

   type Client is limited private;

   procedure Configure
     (This       : in out Client;
      HTTP       : not null Transport_Access;
      Token      : String;
      User_Agent : String;
      Base_URL   : String := Default_API_Base_URL);

   function Perform
     (This          : in out Client;
      Method        : Discord.Transport.HTTP.Method;
      Path          : String;
      Payload       : String := "";
      Authenticated : Boolean := True;
      Audit_Reason  : String := "")
      return Result;

   function Mask_Token
     (Text  : String;
      Token : String)
      return String;

   function Invalid_Response_Error
     (Message : String)
      return Error_Info;

private
   type Client is limited record
      HTTP       : Transport_Access;
      Token      : Ada.Strings.Unbounded.Unbounded_String;
      User_Agent : Ada.Strings.Unbounded.Unbounded_String;
      Base_URL   : Ada.Strings.Unbounded.Unbounded_String;
      Gate       : Discord.Rate_Limits.Request_Gate;
      Limits     : Discord.Rate_Limits.Registry;
   end record;
end Discord.REST;
