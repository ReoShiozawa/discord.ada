with Ada.Strings.Unbounded;
with Discord.Types.Snowflakes;
with Discord.Types.Timestamps;

package Discord.Types.Optional is
   type Optional_State is (Missing, Null_Value, Present);

   type Optional_String (State : Optional_State := Missing) is record
      case State is
         when Present =>
            Value : Ada.Strings.Unbounded.Unbounded_String;
         when Missing | Null_Value =>
            null;
      end case;
   end record;

   type Optional_Boolean (State : Optional_State := Missing) is record
      case State is
         when Present =>
            Value : Boolean;
         when Missing | Null_Value =>
            null;
      end case;
   end record;

   type Optional_Integer (State : Optional_State := Missing) is record
      case State is
         when Present =>
            Value : Integer;
         when Missing | Null_Value =>
            null;
      end case;
   end record;

   type Optional_Snowflake (State : Optional_State := Missing) is record
      case State is
         when Present =>
            Value : Discord.Types.Snowflakes.Snowflake;
         when Missing | Null_Value =>
            null;
      end case;
   end record;

   type Optional_Timestamp (State : Optional_State := Missing) is record
      case State is
         when Present =>
            Value : Discord.Types.Timestamps.Timestamp;
         when Missing | Null_Value =>
            null;
      end case;
   end record;

   function Present_Value (Value : String) return Optional_String;
   function Present_Value (Value : Boolean) return Optional_Boolean;
   function Present_Value (Value : Integer) return Optional_Integer;
   function Present_Value
     (Value : Discord.Types.Snowflakes.Snowflake)
      return Optional_Snowflake;
   function Present_Value
     (Value : Discord.Types.Timestamps.Timestamp)
      return Optional_Timestamp;

   function Is_Missing (Value : Optional_String) return Boolean;
   function Is_Missing (Value : Optional_Boolean) return Boolean;
   function Is_Missing (Value : Optional_Integer) return Boolean;
   function Is_Missing (Value : Optional_Snowflake) return Boolean;
   function Is_Missing (Value : Optional_Timestamp) return Boolean;
end Discord.Types.Optional;
