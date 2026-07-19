with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;

package Discord.Transport.HTTP is
   type Method is
     (HTTP_Get,
      HTTP_Post,
      HTTP_Put,
      HTTP_Patch,
      HTTP_Delete);

   type Header is record
      Name  : Ada.Strings.Unbounded.Unbounded_String;
      Value : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   package Header_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Header);

   protected type Cancellation_Token is
      procedure Cancel;
      function Is_Cancelled return Boolean;
   private
      Cancelled : Boolean := False;
   end Cancellation_Token;

   type Cancellation_Access is access all Cancellation_Token;

   type Request is record
      Request_Method  : Method := HTTP_Get;
      URL             : Ada.Strings.Unbounded.Unbounded_String;
      Headers         : Header_Vectors.Vector;
      Payload         : Ada.Strings.Unbounded.Unbounded_String;
      Connect_Timeout : Duration := 10.0;
      Send_Timeout    : Duration := 30.0;
      Receive_Timeout : Duration := 30.0;
      Cancel          : Cancellation_Access := null;
   end record;

   type Response is record
      Status  : Natural := 0;
      Headers : Header_Vectors.Vector;
      Content : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   type Transport is limited interface;

   function Execute
     (This : in out Transport;
      Item : Request)
      return Response
      is abstract;

   procedure Set_Header
     (Headers : in out Header_Vectors.Vector;
      Name    : String;
      Value   : String);

   function Has_Header
     (Headers : Header_Vectors.Vector;
      Name    : String)
      return Boolean;

   function Get_Header
     (Headers : Header_Vectors.Vector;
      Name    : String;
      Default : String := "")
      return String;
end Discord.Transport.HTTP;
