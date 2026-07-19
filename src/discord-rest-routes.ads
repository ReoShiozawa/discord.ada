with Discord.Transport.HTTP;
with Discord.Types.Snowflakes;

package Discord.REST.Routes is
   function Method_Image
     (Method : Discord.Transport.HTTP.Method)
      return String;

   function Normalize
     (Method : Discord.Transport.HTTP.Method;
      Path   : String)
      return String;

   function API_URL
     (Base_URL : String;
      Path     : String)
      return String;

   function Snowflake_Path
     (Value : Discord.Types.Snowflakes.Snowflake)
      return String;

   function Percent_Encode (Value : String) return String;
end Discord.REST.Routes;
