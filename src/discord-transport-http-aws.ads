package Discord.Transport.HTTP.AWS is
   type Transport is
     new Discord.Transport.HTTP.Transport with private;

   overriding function Execute
     (This : in out Transport;
      Item : Discord.Transport.HTTP.Request)
      return Discord.Transport.HTTP.Response;

private
   type Transport is
     new Discord.Transport.HTTP.Transport with null record;
end Discord.Transport.HTTP.AWS;
