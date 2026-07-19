package Discord.Errors is
   Discord_Error        : exception;
   Configuration_Error  : exception;
   Authentication_Error : exception;
   Transport_Error      : exception;
   HTTP_Error           : exception;
   Rate_Limit_Error     : exception;
   Encode_Error         : exception;
   Decode_Error         : exception;
   WebSocket_Error      : exception;
   Gateway_Error        : exception;
   Queue_Overflow_Error : exception;
end Discord.Errors;
