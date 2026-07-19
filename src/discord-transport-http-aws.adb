with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with AWS.Client;
with AWS.Client.HTTP_Utils;
with AWS.Headers;
with AWS.Messages;
with AWS.Net.Buffered;
with AWS.Response;
with AWS.URL;
with Discord.Errors;
with Discord.Transport.AWS_TLS;

package body Discord.Transport.HTTP.AWS is
   function To_AWS_Headers
     (Source : Discord.Transport.HTTP.Header_Vectors.Vector)
      return Standard.AWS.Headers.List
   is
      use Ada.Strings.Unbounded;
      Result : Standard.AWS.Headers.List;
   begin
      for Item of Source loop
         Result.Add
           (Name  => To_String (Item.Name),
            Value => To_String (Item.Value));
      end loop;

      return Result;
   end To_AWS_Headers;

   function To_Response
     (Source : Standard.AWS.Response.Data)
      return Discord.Transport.HTTP.Response
   is
      use Ada.Strings.Unbounded;
      Source_Headers : constant Standard.AWS.Headers.List :=
        Standard.AWS.Response.Header (Source);
      Result : Discord.Transport.HTTP.Response;
   begin
      Result.Status :=
        Natural'Value
          (Standard.AWS.Messages.Image
             (Standard.AWS.Response.Status_Code (Source)));
      Result.Content :=
        To_Unbounded_String
          (Standard.AWS.Response.Message_Body (Source));

      for Index in 1 .. Source_Headers.Count loop
         Discord.Transport.HTTP.Set_Header
           (Result.Headers,
            Source_Headers.Get_Name (Index),
            Source_Headers.Get_Value (Index));
      end loop;

      return Result;
   end To_Response;

   function Execute_Patch
     (Item    : Discord.Transport.HTTP.Request;
      Headers : Standard.AWS.Headers.List;
      Timeout : Standard.AWS.Client.Timeouts_Values)
      return Standard.AWS.Response.Data
   is
      use Ada.Strings.Unbounded;

      URL_Data   : constant Standard.AWS.URL.Object :=
        Standard.AWS.URL.Parse (To_String (Item.URL));
      Connection : Standard.AWS.Client.HTTP_Connection;
      Result     : Standard.AWS.Response.Data;
      Payload    : constant String := To_String (Item.Payload);
      Path       : constant String :=
        Standard.AWS.URL.Pathname_And_Parameters (URL_Data);
      Host       : constant String :=
        Standard.AWS.URL.Host (URL_Data, IPv6_Brackets => True)
        & Standard.AWS.URL.Port_Not_Default (URL_Data);
      Lines      : Standard.AWS.Headers.List := Headers;
   begin
      Lines.Add ("Host", Host);
      Lines.Add ("Content-Length",
                 Ada.Strings.Fixed.Trim
                   (Natural'Image (Payload'Length), Ada.Strings.Both));
      Lines.Add ("Connection", "close");

      Standard.AWS.Client.Create
        (Connection => Connection,
         Host       => To_String (Item.URL),
         Persistent => False,
         Timeouts   => Timeout,
         User_Agent => "");
      Standard.AWS.Client.HTTP_Utils.Connect (Connection);

      declare
         Socket : constant Standard.AWS.Net.Socket_Access :=
           Standard.AWS.Client.Get_Socket (Connection);
      begin
         Standard.AWS.Net.Buffered.Put_Line
           (Socket.all, "PATCH " & Path & " HTTP/1.1");
         Standard.AWS.Headers.Send_Header
           (Socket.all, Lines, End_Block => True);
         Standard.AWS.Net.Buffered.Put (Socket.all, Payload);
         Standard.AWS.Net.Buffered.Flush (Socket.all);
      end;

      Standard.AWS.Client.HTTP_Utils.Get_Response
        (Connection, Result, Get_Body => True);
      return Result;
   end Execute_Patch;

   overriding function Execute
     (This : in out Transport;
      Item : Discord.Transport.HTTP.Request)
      return Discord.Transport.HTTP.Response
   is
      pragma Unreferenced (This);

      use Ada.Strings.Unbounded;

      Headers : constant Standard.AWS.Headers.List :=
        To_AWS_Headers (Item.Headers);
      Timeout : constant Standard.AWS.Client.Timeouts_Values :=
        Standard.AWS.Client.Timeouts
          (Connect  => Item.Connect_Timeout,
           Send     => Item.Send_Timeout,
           Receive  => Item.Receive_Timeout,
           Response => Item.Receive_Timeout);
      Raw : Standard.AWS.Response.Data;
   begin
      Discord.Transport.AWS_TLS.Ensure;

      if Item.Cancel /= null and then Item.Cancel.Is_Cancelled then
         raise Discord.Errors.Transport_Error with "HTTP request cancelled";
      end if;

      case Item.Request_Method is
         when Discord.Transport.HTTP.HTTP_Get =>
            Raw :=
              Standard.AWS.Client.Get
                (URL                => To_String (Item.URL),
                 Timeouts           => Timeout,
                 Follow_Redirection => False,
                 Headers            => Headers,
                 User_Agent         => "");
         when Discord.Transport.HTTP.HTTP_Post =>
            Raw :=
              Standard.AWS.Client.Post
                (URL          => To_String (Item.URL),
                 Data         => To_String (Item.Payload),
                 Content_Type => "application/json",
                 Timeouts     => Timeout,
                 Headers      => Headers,
                 User_Agent   => "");
         when Discord.Transport.HTTP.HTTP_Put =>
            Raw :=
              Standard.AWS.Client.Put
                (URL        => To_String (Item.URL),
                 Data       => To_String (Item.Payload),
                 Timeouts   => Timeout,
                 Headers    => Headers,
                 User_Agent => "");
         when Discord.Transport.HTTP.HTTP_Patch =>
            Raw := Execute_Patch (Item, Headers, Timeout);
         when Discord.Transport.HTTP.HTTP_Delete =>
            Raw :=
              Standard.AWS.Client.Delete
                (URL        => To_String (Item.URL),
                 Data       => To_String (Item.Payload),
                 Timeouts   => Timeout,
                 Headers    => Headers,
                 User_Agent => "");
      end case;

      if Item.Cancel /= null and then Item.Cancel.Is_Cancelled then
         raise Discord.Errors.Transport_Error with "HTTP request cancelled";
      end if;

      return To_Response (Raw);
   exception
      when Discord.Errors.Transport_Error =>
         raise;
      when Error : others =>
         raise Discord.Errors.Transport_Error with
           "AWS HTTP request failed: "
           & Ada.Exceptions.Exception_Name (Error);
   end Execute;
end Discord.Transport.HTTP.AWS;
