with AUnit.Simple_Test_Cases;
with Discord_Ada_Commands_Test;
with Discord_Ada_Client_Test;
with Discord_Ada_Core_Test;
with Discord_Ada_Gateway_Test;
with Discord_Ada_Transport_Test;

package body Discord_Ada_Test_Suite is
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test
        (AUnit.Simple_Test_Cases.Test_Case_Access'
           (new Discord_Ada_Core_Test.Test));
      Result.Add_Test
        (AUnit.Simple_Test_Cases.Test_Case_Access'
           (new Discord_Ada_Transport_Test.Test));
      Result.Add_Test
        (AUnit.Simple_Test_Cases.Test_Case_Access'
           (new Discord_Ada_Gateway_Test.Test));
      Result.Add_Test
        (AUnit.Simple_Test_Cases.Test_Case_Access'
           (new Discord_Ada_Client_Test.Test));
      Result.Add_Test
        (AUnit.Simple_Test_Cases.Test_Case_Access'
           (new Discord_Ada_Commands_Test.Test));
      return Result;
   end Suite;
end Discord_Ada_Test_Suite;
