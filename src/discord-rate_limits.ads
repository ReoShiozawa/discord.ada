with Ada.Containers.Vectors;
with Ada.Real_Time;
with Ada.Strings.Unbounded;
with Discord.Transport.HTTP;

package Discord.Rate_Limits is
   protected type Request_Gate is
      entry Acquire;
      procedure Release;
   private
      Busy : Boolean := False;
   end Request_Gate;

   type Registry is tagged private;

   function Delay_Before
     (This      : Registry;
      Route_Key : String)
      return Duration;

   procedure Observe
     (This      : in out Registry;
      Route_Key : String;
      Response  : Discord.Transport.HTTP.Response);

   function Retry_After
     (Response : Discord.Transport.HTTP.Response)
      return Duration;

   function Is_Global
     (Response : Discord.Transport.HTTP.Response)
      return Boolean;

private
   type Bucket_State is record
      Route_Key   : Ada.Strings.Unbounded.Unbounded_String;
      Bucket_Id   : Ada.Strings.Unbounded.Unbounded_String;
      Remaining   : Natural := Natural'Last;
      Available_At : Ada.Real_Time.Time := Ada.Real_Time.Time_First;
   end record;

   package Bucket_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Bucket_State);

   type Registry is tagged record
      Buckets          : Bucket_Vectors.Vector;
      Global_Available : Ada.Real_Time.Time := Ada.Real_Time.Time_First;
   end record;
end Discord.Rate_Limits;
