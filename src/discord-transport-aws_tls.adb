with Ada.Directories;
with Ada.Environment_Variables;
with AWS.Net.SSL;

package body Discord.Transport.AWS_TLS is
   function CA_Bundle return String is
      use Ada.Directories;
   begin
      if Ada.Environment_Variables.Exists ("SSL_CERT_FILE")
        and then
          Ada.Environment_Variables.Value ("SSL_CERT_FILE")'Length > 0
      then
         return Ada.Environment_Variables.Value ("SSL_CERT_FILE");
      elsif Exists ("/etc/ssl/certs/ca-certificates.crt") then
         return "/etc/ssl/certs/ca-certificates.crt";
      elsif Exists ("/etc/ssl/cert.pem") then
         return "/etc/ssl/cert.pem";
      elsif Exists ("/opt/homebrew/etc/openssl@3/cert.pem") then
         return "/opt/homebrew/etc/openssl@3/cert.pem";
      elsif Exists ("/usr/local/etc/openssl@3/cert.pem") then
         return "/usr/local/etc/openssl@3/cert.pem";
      else
         return "";
      end if;
   end CA_Bundle;

   function Configure return Boolean is
   begin
      Standard.AWS.Net.SSL.Initialize_Default_Config
        (Security_Mode        => Standard.AWS.Net.SSL.TLS_Client,
         Server_Certificate   => "",
         Server_Key           => "",
         Client_Certificate   => "",
         Exchange_Certificate => False,
         Check_Certificate    => True,
         Trusted_CA_Filename  => CA_Bundle);
      return True;
   end Configure;

   Configured : constant Boolean := Configure;

   procedure Ensure is
   begin
      if not Configured then
         raise Program_Error with "AWS TLS initialization failed";
      end if;
   end Ensure;
end Discord.Transport.AWS_TLS;
