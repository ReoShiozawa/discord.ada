with AUnit.Reporter.Text;
with AUnit.Run;
with Discord_Ada_Test_Suite;

procedure Test_Discord_Ada is
   procedure Run is new AUnit.Run.Test_Runner
     (Discord_Ada_Test_Suite.Suite);

   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   Run (Reporter);
end Test_Discord_Ada;
