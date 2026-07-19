package Discord.Gateway.Close_Codes is
   type Close_Action is
     (Reconnect_And_Resume,
      Reconnect_And_Identify,
      Stop);

   function Action_For (Code : Natural) return Close_Action;
   function Description (Code : Natural) return String;
end Discord.Gateway.Close_Codes;
