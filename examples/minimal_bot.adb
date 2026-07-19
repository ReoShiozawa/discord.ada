with Discord.Client;
with Discord.Gateway.Intents;
with Minimal_Bot_Handlers;

procedure Minimal_Bot is
   use type Discord.Gateway.Intents.Intent_Set;
   Bot : Discord.Client.Client;
begin
   Discord.Client.Configure
     (Bot,
      Token      => Discord.Client.Token_From_Environment,
      Intents    =>
        Discord.Gateway.Intents.Guilds
        or Discord.Gateway.Intents.Guild_Messages
        or Discord.Gateway.Intents.Message_Content,
      User_Agent => "Discord_Ada/minimal_bot");
   Discord.Client.On_Message
     (Bot, Minimal_Bot_Handlers.On_Message'Access);
   Discord.Client.Run (Bot);
end Minimal_Bot;
