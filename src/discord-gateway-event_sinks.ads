with Ada.Strings.Unbounded;
with Discord.JSON;

package Discord.Gateway.Event_Sinks is
   type Event is record
      Name         : Ada.Strings.Unbounded.Unbounded_String;
      Data         : Discord.JSON.Value := Discord.JSON.Null_Value;
      Has_Sequence : Boolean := False;
      Sequence     : Long_Long_Integer := 0;
   end record;

   type Sink is limited interface;
   procedure Submit
     (This : in out Sink;
      Item : Event)
      is abstract;

   type Sink_Access is access all Sink'Class;
end Discord.Gateway.Event_Sinks;
