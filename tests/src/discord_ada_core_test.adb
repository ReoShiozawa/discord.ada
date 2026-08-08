with Ada.Calendar;
with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Discord.Cache;
with Discord.Errors;
with Discord.Gateway.Intents;
with Discord.JSON;
with Discord.JSON.Encode;
with Discord.Models.Channels;
with Discord.Models.Guilds;
with Discord.Models.Messages;
with Discord.Models.Users;
with Discord.Types.Optional;
with Discord.Types.Permissions;
with Discord.Types.Snowflakes;
with Discord.Types.Timestamps;

package body Discord_Ada_Core_Test is
   use type Ada.Calendar.Time;
   use type Discord.Gateway.Intents.Intent_Set;
   use type Discord.Types.Optional.Optional_State;
   use type Discord.Types.Permissions.Permission_Set;
   use type Discord.Types.Snowflakes.Snowflake;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Discord_Ada Phase 1 core types and JSON");
   end Name;

   overriding procedure Run_Test (T : in out Test) is
      pragma Unreferenced (T);

      use AUnit.Assertions;
      use Ada.Strings.Unbounded;

      Maximum_Snowflake : constant Discord.Types.Snowflakes.Snowflake :=
        Discord.Types.Snowflakes.Parse ("18446744073709551615");

      Selected_Intents : constant Discord.Gateway.Intents.Intent_Set :=
        Discord.Gateway.Intents.Guilds
        or Discord.Gateway.Intents.Guild_Messages;

      User_Data : constant Discord.Models.Users.User :=
        Discord.Models.Users.Decode
          ("{"
           & """id"":""80351110224678912"","
           & """username"":""Nelly"","
           & """discriminator"":""1337"","
           & """global_name"":null,"
           & """avatar"":""abc"","
           & """unknown_future_field"":true"
           & "}");

      Channel_Data : constant Discord.Models.Channels.Channel :=
        Discord.Models.Channels.Decode
          ("{"
           & """id"":""123"","
           & """type"":0,"
           & """guild_id"":""456"","
           & """name"":""general"","
           & """parent_id"":null"
           & "}");

      Message_Data : constant Discord.Models.Messages.Message :=
        Discord.Models.Messages.Decode
          ("{"
           & """id"":""1000"","
           & """channel_id"":""123"","
           & """author"":{"
           & """id"":""80351110224678912"","
           & """username"":""Nelly"","
           & """discriminator"":""1337"","
           & """global_name"":null,"
           & """avatar"":null"
           & "},"
           & """content"":""hello"","
           & """timestamp"":""2026-07-17T00:00:00+00:00"","
           & """edited_timestamp"":null,"
           & """tts"":false,"
           & """mention_everyone"":false,"
           & """pinned"":true,"
           & """type"":0"
           & "}");

      Timestamp_UTC : constant Discord.Types.Timestamps.Timestamp :=
        Discord.Types.Timestamps.Parse ("2026-07-17T00:00:00Z");

      Timestamp_Offset : constant Discord.Types.Timestamps.Timestamp :=
        Discord.Types.Timestamps.Parse ("2026-07-17T09:00:00+09:00");
   begin
      Assert
        (Discord.Types.Snowflakes.Image (Maximum_Snowflake)
         = "18446744073709551615",
         "Snowflake image must preserve all unsigned 64-bit digits");

      Assert
        (Discord.Types.Snowflakes.Created_At (0)
         = Ada.Calendar.Time_Of (2015, 1, 1),
         "Snowflake zero must map to the Discord epoch");

      Assert
        (Discord.Gateway.Intents.Contains
           (Selected_Intents, Discord.Gateway.Intents.Guilds),
         "Selected intents must contain Guilds");

      Assert
        (not Discord.Gateway.Intents.Contains
           (Selected_Intents, Discord.Gateway.Intents.Message_Content),
         "Selected intents must not gain privileged intents");
      Assert
        (User_Data.Id
         = Discord.Types.Snowflakes.Parse ("80351110224678912"),
         "User id was not decoded");
      Assert
        (To_String (User_Data.Username) = "Nelly",
         "User username was not decoded");
      Assert
        (User_Data.Global_Name.State
         = Discord.Types.Optional.Null_Value,
         "Explicit JSON null must remain Null_Value");
      Assert
        (User_Data.Bot.State = Discord.Types.Optional.Missing,
         "Absent JSON fields must remain Missing");

      Assert
        (Channel_Data.Guild_Id.State = Discord.Types.Optional.Present,
         "Channel guild id must be present");
      Assert
        (Channel_Data.Parent_Id.State
         = Discord.Types.Optional.Null_Value,
         "Channel parent null must be preserved");

      Assert
        (To_String (Message_Data.Content) = "hello",
         "Message content was not decoded");
      Assert
        (Message_Data.Pinned,
         "Message boolean fields were not decoded");
      Assert
        (Message_Data.Edited_Timestamp.State
         = Discord.Types.Optional.Null_Value,
         "Nullable message timestamp was not preserved");

      Assert
        (Timestamp_UTC = Timestamp_Offset,
         "RFC 3339 timezone offsets must normalize to the same instant");

      Assert
        (Discord.Types.Permissions.Contains
           (Discord.Types.Permissions.Send_Messages
            or Discord.Types.Permissions.Send_Polls,
            Discord.Types.Permissions.Send_Polls),
         "permission bit sets must preserve high permission bits");

      declare
         Object : Discord.JSON.Value := Discord.JSON.Create_Object;
      begin
         Discord.JSON.Encode.Set
           (Object,
            "id",
            Discord.Types.Snowflakes.Parse ("123"));
         Discord.JSON.Encode.Set
           (Object,
            "nullable",
            Discord.Types.Optional.Optional_String'
              (State => Discord.Types.Optional.Null_Value));
         Discord.JSON.Encode.Set
           (Object,
            "missing",
            Discord.Types.Optional.Optional_String'
              (State => Discord.Types.Optional.Missing));

         Assert
           (Discord.JSON.Has_Field (Object, "id"),
            "JSON encoding must include snowflakes as strings");
         Assert
           (Discord.JSON.Is_Null
              (Discord.JSON.Field (Object, "nullable")),
            "JSON encoding must preserve explicit null");
         Assert
           (not Discord.JSON.Has_Field (Object, "missing"),
            "JSON encoding must omit Missing values");
      end;

      declare
         Cache : Discord.Cache.Object;
         Found : Boolean;
         Cached_User : Discord.Models.Users.User;
         Cached_Guild : Discord.Models.Guilds.Guild;
         Cached_Channel : Discord.Models.Channels.Channel;
         Second_User : constant Discord.Models.Users.User :=
           Discord.Models.Users.Decode
             ("{""id"":""2"",""username"":""Another"","
              & """discriminator"":""0"",""global_name"":null,"
              & """avatar"":null}");
         Guild : constant Discord.Models.Guilds.Guild :=
           Discord.Models.Guilds.Decode
             ("{""id"":""77"",""name"":""Cache Guild""}");
      begin
         Discord.Cache.Configure
           (Cache,
            (User_Capacity    => 1,
             Guild_Capacity   => 1,
             Channel_Capacity => 1));
         Discord.Cache.Store (Cache, User_Data);
         Discord.Cache.Store (Cache, Second_User);
         Discord.Cache.Find (Cache, User_Data.Id, Found, Cached_User);
         Assert
           (not Found and then Discord.Cache.User_Count (Cache) = 1,
            "a full user cache must evict its least recently used entry");
         Discord.Cache.Find (Cache, Second_User.Id, Found, Cached_User);
         Assert
           (Found and then Cached_User.Id = Second_User.Id,
            "the most recently stored user must remain cached");

         Discord.Cache.Store (Cache, Guild);
         Discord.Cache.Find (Cache, Guild.Id, Found, Cached_Guild);
         Assert
           (Found and then Cached_Guild.Id = Guild.Id,
            "Guild cache lookups must return the stored Guild");
         Discord.Cache.Remove_Guild (Cache, Guild.Id);
         Discord.Cache.Find (Cache, Guild.Id, Found, Cached_Guild);
         Assert (not Found, "Guild delete must invalidate the cached Guild");

         Discord.Cache.Store (Cache, Channel_Data);
         Discord.Cache.Find (Cache, Channel_Data.Id, Found, Cached_Channel);
         Assert
           (Found and then Cached_Channel.Id = Channel_Data.Id,
            "Channel cache lookups must return the stored Channel");
         Discord.Cache.Remove_Channel (Cache, Channel_Data.Id);
         Discord.Cache.Find (Cache, Channel_Data.Id, Found, Cached_Channel);
         Assert (not Found, "Channel delete must invalidate the cache entry");
      end;

      declare
         Raised : Boolean := False;
      begin
         begin
            declare
               Invalid : constant Discord.Types.Snowflakes.Snowflake :=
                 Discord.Types.Snowflakes.Parse ("-1");
               pragma Unreferenced (Invalid);
            begin
               null;
            end;
         exception
            when Discord.Errors.Decode_Error =>
               Raised := True;
         end;

         Assert (Raised, "Invalid snowflakes must raise Decode_Error");
      end;

      declare
         Raised  : Boolean := False;
         Message : Unbounded_String;
      begin
         begin
            declare
               Invalid : constant Discord.Models.Users.User :=
                 Discord.Models.Users.Decode
                   ("{""id"":""1"",""avatar"":null}");
               pragma Unreferenced (Invalid);
            begin
               null;
            end;
         exception
            when Error : Discord.Errors.Decode_Error =>
               Raised := True;
               Message :=
                 To_Unbounded_String
                   (Ada.Exceptions.Exception_Message (Error));
         end;

         Assert
           (Raised,
            "Missing required model fields must raise Decode_Error");
         Assert
           (Ada.Strings.Fixed.Index
              (To_String (Message), "$.username") /= 0,
            "Decode errors must include the failing field path");
      end;

      declare
         Raised : Boolean := False;
      begin
         begin
            declare
               Invalid : constant Discord.JSON.Value :=
                 Discord.JSON.Parse ("{not-json}");
               pragma Unreferenced (Invalid);
            begin
               null;
            end;
         exception
            when Discord.Errors.Decode_Error =>
               Raised := True;
         end;

         Assert (Raised, "Malformed JSON must raise Decode_Error");
      end;
   end Run_Test;
end Discord_Ada_Core_Test;
