with Discord.Models.Users;

package Discord.REST.Users is
   type User_Result (Success : Boolean := False) is record
      case Success is
         when True =>
            Item : Discord.Models.Users.User;
         when False =>
            Error : Discord.REST.Error_Info;
      end case;
   end record;

   function Get_Current_User
     (This : in out Discord.REST.Client)
      return User_Result;
end Discord.REST.Users;
