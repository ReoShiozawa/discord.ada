with Ada.Containers.Vectors;

package Discord.Transport.HTTP.Mock is
   type Transport is
     new Discord.Transport.HTTP.Transport with private;

   overriding function Execute
     (This : in out Transport;
      Item : Discord.Transport.HTTP.Request)
      return Discord.Transport.HTTP.Response;

   procedure Enqueue
     (This : in out Transport;
      Item : Discord.Transport.HTTP.Response);

   procedure Clear (This : in out Transport);

   function Request_Count (This : Transport) return Natural;
   function Recorded_Request
     (This  : Transport;
      Index : Positive)
      return Discord.Transport.HTTP.Request;

private
   package Request_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Discord.Transport.HTTP.Request);

   package Response_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Discord.Transport.HTTP.Response);

   type Transport is
     new Discord.Transport.HTTP.Transport with record
      Requests  : Request_Vectors.Vector;
      Responses : Response_Vectors.Vector;
   end record;
end Discord.Transport.HTTP.Mock;
