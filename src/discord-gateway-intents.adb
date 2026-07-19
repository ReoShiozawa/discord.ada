package body Discord.Gateway.Intents is
   function Contains (Set : Intent_Set; Intent : Intent_Set) return Boolean is
     ((Set and Intent) = Intent);

   function To_Unsigned_32 (Set : Intent_Set) return Interfaces.Unsigned_32 is
     (Interfaces.Unsigned_32 (Set));
end Discord.Gateway.Intents;
