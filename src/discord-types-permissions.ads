package Discord.Types.Permissions is
   type Permission_Set is mod 2 ** 64
     with Size => 64;

   No_Permissions : constant Permission_Set := 0;
   Administrator  : constant Permission_Set := 2 ** 3;
   Manage_Channels : constant Permission_Set := 2 ** 4;
   Manage_Guild    : constant Permission_Set := 2 ** 5;
   Add_Reactions   : constant Permission_Set := 2 ** 6;
   View_Audit_Log  : constant Permission_Set := 2 ** 7;
   Send_Messages   : constant Permission_Set := 2 ** 11;
   Manage_Messages : constant Permission_Set := 2 ** 13;
   Embed_Links     : constant Permission_Set := 2 ** 14;
   Attach_Files    : constant Permission_Set := 2 ** 15;
   Read_Message_History : constant Permission_Set := 2 ** 16;
   Mention_Everyone : constant Permission_Set := 2 ** 17;
   Use_External_Emojis : constant Permission_Set := 2 ** 18;
   Connect          : constant Permission_Set := 2 ** 20;
   Speak            : constant Permission_Set := 2 ** 21;
   Manage_Roles     : constant Permission_Set := 2 ** 28;
   Manage_Webhooks  : constant Permission_Set := 2 ** 29;
   Manage_Emojis_And_Stickers : constant Permission_Set := 2 ** 30;
   Use_Application_Commands : constant Permission_Set := 2 ** 31;
   Moderate_Members : constant Permission_Set := 2 ** 40;
   View_Creator_Monetization_Analytics :
     constant Permission_Set := 2 ** 41;
   Use_Soundboard : constant Permission_Set := 2 ** 42;
   Send_Voice_Messages : constant Permission_Set := 2 ** 46;
   Send_Polls : constant Permission_Set := 2 ** 49;

   function Parse (Value : String) return Permission_Set;
   function Image (Value : Permission_Set) return String;
   function Contains
     (Set        : Permission_Set;
      Permission : Permission_Set)
      return Boolean;
end Discord.Types.Permissions;
