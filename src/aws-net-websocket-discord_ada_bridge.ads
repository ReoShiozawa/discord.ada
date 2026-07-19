with Ada.Strings.Unbounded;

package AWS.Net.WebSocket.Discord_Ada_Bridge is
   function Take_Buffered_Input
     (Socket : in out AWS.Net.WebSocket.Object'Class)
      return Ada.Strings.Unbounded.Unbounded_String;
end AWS.Net.WebSocket.Discord_Ada_Bridge;
