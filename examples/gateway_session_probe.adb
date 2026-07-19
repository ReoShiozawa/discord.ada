with Ada.Environment_Variables;
with Ada.Text_IO;
with Discord.Gateway.Intents;
with Discord.Gateway.Session;
with Discord.Transport.WebSocket.AWS;

procedure Gateway_Session_Probe is
   Socket  : aliased Discord.Transport.WebSocket.AWS.Transport;
   Session : Discord.Gateway.Session.Object;
   Ready   : Boolean;
begin
   if not Ada.Environment_Variables.Exists ("DISCORD_BOT_TOKEN") then
      raise Program_Error with
        "set DISCORD_BOT_TOKEN to run the authenticated Gateway probe";
   end if;

   Discord.Gateway.Session.Configure
     (Session,
      Socket  => Socket'Unchecked_Access,
      Token   => Ada.Environment_Variables.Value ("DISCORD_BOT_TOKEN"),
      Intents => Discord.Gateway.Intents.Guilds);
   Discord.Gateway.Session.Start (Session);
   Discord.Gateway.Session.Wait_Until_Ready
     (Session, Timeout => 30.0, Succeeded => Ready);

   if not Ready then
      raise Program_Error with
        "Gateway session did not reach Ready: "
        & Discord.Gateway.Session.Last_Error (Session);
   end if;

   Ada.Text_IO.Put_Line
     ("Discord Gateway READY; session and sequence were saved");
   Discord.Gateway.Session.Stop (Session);
end Gateway_Session_Probe;
