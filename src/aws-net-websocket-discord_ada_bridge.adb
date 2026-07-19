with Ada.Streams;
with AWS.Net.Buffered;

package body AWS.Net.WebSocket.Discord_Ada_Bridge is
   function Take_Buffered_Input
     (Socket : in out AWS.Net.WebSocket.Object'Class)
      return Ada.Strings.Unbounded.Unbounded_String
   is
      Parent : AWS.Net.WebSocket.Object renames
        AWS.Net.WebSocket.Object (Socket);
      Buffer : Ada.Streams.Stream_Element_Array (1 .. 4_096);
      Last   : Ada.Streams.Stream_Element_Offset;
      Result : Ada.Strings.Unbounded.Unbounded_String;
   begin
      loop
         AWS.Net.Buffered.Read_Buffer
           (Parent.Socket.all, Buffer, Last);
         exit when Last < Buffer'First;

         for Element of Buffer (Buffer'First .. Last) loop
            Ada.Strings.Unbounded.Append
              (Result,
               Standard.Character'Val (Natural (Element)));
         end loop;
      end loop;

      return Result;
   end Take_Buffered_Input;
end AWS.Net.WebSocket.Discord_Ada_Bridge;
