with Ada.Strings.Unbounded;
with Discord.REST;

package Discord.Gateway.Discovery is
   type Session_Start_Limit is record
      Total           : Natural := 0;
      Remaining       : Natural := 0;
      Reset_After     : Duration := 0.0;
      Max_Concurrency : Positive := 1;
   end record;

   type Gateway_Info is record
      URL                 : Ada.Strings.Unbounded.Unbounded_String;
      Recommended_Shards  : Positive := 1;
      Session_Start       : Session_Start_Limit;
      Has_Session_Limits  : Boolean := False;
   end record;

   type Result (Success : Boolean := False) is record
      case Success is
         when True  => Info : Gateway_Info;
         when False => Error : Discord.REST.Error_Info;
      end case;
   end record;

   --  Bot=True uses the authenticated Get Gateway Bot endpoint and includes
   --  shard/session-start metadata. Bot=False uses the public Get Gateway.
   function Get_Gateway
     (Client : in out Discord.REST.Client;
      Bot    : Boolean := True)
      return Result;
end Discord.Gateway.Discovery;
