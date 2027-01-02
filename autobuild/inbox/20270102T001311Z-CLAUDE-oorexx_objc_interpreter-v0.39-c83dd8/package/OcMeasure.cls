/* OcMeasure.cls -- units, measurements and their text, transformers of values,
 *  names of persons, lists and spans of time in words.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26.
 *  Which classes were wanted: Muse's list of Apple's API, v0.11.0 and v0.12.0.
 *  Names, symbols and factors of the units: the tables of Apple's pages for UnitLength,
 *  UnitMass and so on. They are rounded there (a mile is 1609.34 m), and so are the results. */
::requires "OcRest.cls"
::options digits 60

::class OcMeasure public subclass OcRest
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
/* a unit: name, symbol (_ is a blank), factor and what is added to reach the base unit, the first one */
::constant UNITS_NSUnitLength "meters m 1|megameters Mm 1000000|kilometers km 1000|hectometers hm 100|decameters dam 10|decimeters dm 0.1|centimeters cm 0.01|millimeters mm 0.001|micrometers µm 0.000001|nanometers nm 1e-9|picometers pm 1e-12|inches in 0.0254|feet ft 0.3048|yards yd 0.9144|miles mi 1609.34|scandinavianMiles smi 10000|lightyears ly 9.461e+15|nauticalMiles NM 1852|fathoms ftm 1.8288|furlongs fur 201.168|astronomicalUnits au 1.496e+11|parsecs pc 3.086e+16"
::constant UNITS_NSUnitMass "kilograms kg 1|grams g 0.001|decigrams dg 0.0001|centigrams cg 0.00001|milligrams mg 0.000001|micrograms µg 1e-9|nanograms ng 1e-12|picograms pg 1e-15|ounces oz 0.0283495|pounds lb 0.453592|stones st 0.157473|metricTons t 1000|shortTons ton 907.185|carats ct 0.0002|ouncesTroy oz_t 0.03110348|slugs slug 14.5939"
::constant UNITS_NSUnitDuration "seconds sec 1|minutes min 60|hours hr 3600"
::constant UNITS_NSUnitEnergy "joules J 1|kilojoules kJ 1000|kilocalories kCal 4184|calories cal 4.184|kilowattHours kWh 3600000"
::constant UNITS_NSUnitPower "watts W 1|terawatts TW 1e12|gigawatts GW 1e9|megawatts MW 1000000|kilowatts kW 1000|milliwatts mW 0.001|microwatts µW 0.000001|nanowatts nW 1e-9|picowatts pW 1e-12|femtowatts fW 1e-15|horsepower hp 745.7"
::constant UNITS_NSUnitSpeed "metersPerSecond m/s 1|kilometersPerHour km/h 0.277778|milesPerHour mph 0.44704|knots kn 0.514444"
::constant UNITS_NSUnitAngle "degrees ° 1|arcMinutes ʹ 0.016667|arcSeconds ʺ 0.00027778|radians rad 57.2958|gradians grad 0.9|revolutions rev 360"
::constant UNITS_NSUnitTemperature "kelvin K 1|celsius °C 1 273.15|fahrenheit °F 0.55555555555556 255.37222222222427"
::constant UNITS_NSUnitPressure "newtonsPerMetersSquared N/m² 1|gigapascals GPa 1e9|megapascals MPa 1000000|kilopascals kPa 1000|hectopascals hPa 100|inchesOfMercury inHg 3386.39|bars bar 100000|millibars mbar 100|millimetersOfMercury mmHg 133.322|poundsForcePerSquareInch psi 6894.76"
::constant UNITS_NSUnitArea "squareMeters m² 1|squareMegameters Mm² 1e12|squareKilometers km² 1000000|squareCentimeters cm² 0.0001|squareMillimeters mm² 0.000001|squareMicrometers µm² 1e-12|squareNanometers nm² 1e-18|squareInches in² 0.00064516|squareFeet ft² 0.092903|squareYards yd² 0.836127|squareMiles mi² 2.59e+6|acres ac 4046.86|ares a 100|hectares ha 10000"
::constant UNITS_NSUnitVolume "liters L 1|megaliters ML 1000000|kiloliters kL 1000|deciliters dL 0.1|centiliters cL 0.01|milliliters mL 0.001|cubicKilometers km³ 1e12|cubicMeters m³ 1000|cubicDecimeters dm³ 1|cubicCentimeters cm³ 0.001|cubicMillimeters mm³ 0.000001|cubicInches in³ 0.0163871|cubicFeet ft³ 28.3168|cubicYards yd³ 764.555|cubicMiles mi³ 4.168e+12|acreFeet af 1.233e+6|bushels bsh 35.2391|teaspoons tsp 0.00492892|tablespoons tbsp 0.0147868|fluidOunces fl_oz 0.0295735|cups cup 0.24|pints pt 0.473176|quarts qt 0.946353|gallons gal 3.78541|imperialTeaspoons tsp 0.00591939|imperialTablespoons tbsp 0.0177582|imperialFluidOunces fl_oz 0.0284131|imperialPints pt 0.568261|imperialQuarts qt 1.13652|imperialGallons gal 4.54609|metricCups metric_cup 0.25"
/* what only is set and read: name=type; an object is kept, a copy where Apple's header says so */
::constant SLOTS_NSPersonNameComponents "namePrefix=copy givenName=copy middleName=copy familyName=copy nameSuffix=copy nickname=copy phoneticRepresentation=copy"
::constant SLOTS_NSPersonNameComponentsFormatter "style=long phonetic=bool"
::constant SLOTS_NSDateComponentsFormatter "unitsStyle=long allowedUnits=ulong zeroFormattingBehavior=ulong:1 calendar=copy referenceDate=copy allowsFractionalUnits=bool maximumUnitCount=long collapsesLargestUnit=bool includesApproximationPhrase=bool includesTimeRemainingPhrase=bool formattingContext=long"
::constant SLOTS_NSListFormatter "itemFormatter=copy"
::constant SLOTS_NSRelativeDateTimeFormatter "dateTimeStyle=long unitsStyle=long formattingContext=long calendar=copy"
::constant SLOTS_NSMeasurementFormatter "unitOptions=ulong unitStyle=long:2"
::constant SLOTS_NSLengthFormatter "unitStyle=long:2 forPersonHeightUse=bool"
::constant SLOTS_NSMassFormatter "unitStyle=long:2 forPersonMassUse=bool"
::constant SLOTS_NSEnergyFormatter "unitStyle=long:2 forFoodEnergyUse=bool"
::constant HI_NSPersonNameComponents "copy copyWithZone: isEqual: hash description"
::constant HI_NSPersonNameComponentsFormatter "stringFromPersonNameComponents: isPhonetic"
::constant HC_NSPersonNameComponentsFormatter "localizedStringFromPersonNameComponents:style:options:"
::constant HI_NSListFormatter "stringFromItems: stringForObjectValue: locale setLocale:"
::constant HC_NSListFormatter "localizedStringByJoiningStrings:"
::constant HI_NSRelativeDateTimeFormatter "localizedStringFromTimeInterval: localizedStringForDate:relativeToDate: locale setLocale:"
::constant HI_NSMeasurementFormatter "stringFromMeasurement: stringFromUnit: numberFormatter setNumberFormatter: locale setLocale:"
::constant HI_NSLengthFormatter "stringFromValue:unit: unitStringFromValue:unit: stringFromMeters: numberFormatter setNumberFormatter: isForPersonHeightUse"
::constant HI_NSMassFormatter "stringFromValue:unit: unitStringFromValue:unit: stringFromKilograms: numberFormatter setNumberFormatter: isForPersonMassUse"
::constant HI_NSEnergyFormatter "stringFromValue:unit: unitStringFromValue:unit: stringFromJoules: numberFormatter setNumberFormatter: isForFoodEnergyUse"
::constant HI_NSUnit "initWithSymbol: symbol copy copyWithZone: isEqual: hash description"
::constant HI_NSDimension "initWithSymbol:converter: converter"
::constant HC_NSDimension "baseUnit"
::constant HI_NSUnitConverter "baseUnitValueFromValue: valueFromBaseUnitValue:"
::constant HI_NSUnitConverterLinear "baseUnitValueFromValue: valueFromBaseUnitValue: initWithCoefficient: initWithCoefficient:constant: coefficient constant"
::constant HI_NSMeasurement "initWithDoubleValue:unit: doubleValue unit canBeConvertedToUnit: measurementByConvertingToUnit: measurementByAddingMeasurement: measurementBySubtractingMeasurement: copy copyWithZone: isEqual: hash description"
::constant HI_NSValueTransformer "transformedValue: reverseTransformedValue:"
::constant HC_NSValueTransformer "valueTransformerForName: setValueTransformer:forName: valueTransformerNames allowsReverseTransformation transformedValueClass"
::constant HI_NSFormatter "stringForObjectValue: getObjectValue:forString:errorDescription: editingStringForObjectValue:"
::constant HI_NSAttributedString "init"
::constant HC_NSDecimalNumber "numberWithDouble: numberWithFloat: numberWithInt: numberWithInteger: numberWithLong: numberWithLongLong: numberWithUnsignedInteger: numberWithUnsignedInt: numberWithBool: notANumber minimumDecimalNumber maximumDecimalNumber decimalNumberWithMantissa:exponent:isNegative: decimalNumberWithString:locale: defaultBehavior setDefaultBehavior: decimalNumberWithString:"
::constant HI_NSIndexSet "description"
::constant HI_NSDecimalNumber "initWithDouble: initWithFloat: initWithInt: initWithInteger: initWithLong: initWithLongLong: initWithUnsignedInteger: initWithUnsignedInt: initWithBool: initWithString: initWithString:locale: initWithMantissa:exponent:isNegative: decimalNumberByAdding: decimalNumberBySubtracting: decimalNumberByMultiplyingBy: decimalNumberByDividingBy: decimalNumberByAdding:withBehavior: decimalNumberBySubtracting:withBehavior: decimalNumberByMultiplyingBy:withBehavior: decimalNumberByDividingBy:withBehavior: decimalNumberByRaisingToPower: decimalNumberByRaisingToPower:withBehavior: decimalNumberByMultiplyingByPowerOf10: decimalNumberByMultiplyingByPowerOf10:withBehavior: decimalNumberByRoundingAccordingToBehavior: compare: isEqualToNumber: descriptionWithLocale: doubleValue hash boolValue longValue longLongValue unsignedIntegerValue unsignedLongValue copyWithZone:"
::constant HC_NSDecimalNumberHandler "defaultDecimalNumberHandler decimalNumberHandlerWithRoundingMode:scale:raiseOnExactness:raiseOnOverflow:raiseOnUnderflow:raiseOnDivideByZero:"
::constant HI_NSDecimalNumberHandler "initWithRoundingMode:scale:raiseOnExactness:raiseOnOverflow:raiseOnUnderflow:raiseOnDivideByZero: roundingMode scale exceptionDuringOperation:error:leftOperand:rightOperand:"
::constant HC_NSSortDescriptor "sortDescriptorWithKey:ascending:comparator:"
::constant HI_NSDate "description"
::constant HI_NSNotification "description"
::constant HI_NSRegularExpression "description"
::constant HI_NSTextCheckingResult "description"
::constant HI_NSURLComponents "description"
::constant HI_NSCountedSet "description"
::constant HI_NSSortDescriptor "description initWithKey:ascending:comparator: comparator compareObject:toObject: reversedSortDescriptor selector copy copyWithZone:"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "HI_"; if ofClass then k = "HC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  if ofClass then do; if self~hasMethod("UNITS_" || cls) then do u over self~sendWith("UNITS_" || cls, .array~new)~makeArray("|"); l~append(u~word(1)); end; end
  else if self~hasMethod("SLOTS_" || cls) then do s over self~sendWith("SLOTS_" || cls, .array~new)~makeArray(" "); parse var s n "="; l~append(n); l~append("set" || n~left(1)~upper || n~substr(2) || ":"); end
  return l
::constant measureAnswers "allowedUnits=ulong zeroFormattingBehavior=ulong allowsFractionalUnits=bool maximumUnitCount=long collapsesLargestUnit=bool includesApproximationPhrase=bool includesTimeRemainingPhrase=bool boolValue=bool longValue=long longLongValue=longlong unsignedIntegerValue=ulong unsignedLongValue=ulong setDefaultBehavior:=void roundingMode=ulong scale=short doubleValue=double canBeConvertedToUnit:=bool baseUnitValueFromValue:=double valueFromBaseUnitValue:=double coefficient=double constant=double allowsReverseTransformation=bool setValueTransformer:forName:=void setNumberFormatter:=void setLocale:=void compareObject:toObject:=long getObjectValue:forString:errorDescription:=bool selector=: isPhonetic=bool isForPersonHeightUse=bool isForPersonMassUse=bool isForFoodEnergyUse=bool style=long phonetic=bool dateTimeStyle=long unitsStyle=long formattingContext=long unitOptions=ulong unitStyle=long forPersonHeightUse=bool forPersonMassUse=bool forFoodEnergyUse=bool transformedValueClass=#"
::method nativeAnswer unguarded
  use strict arg sel
  p = (" "self~measureAnswers" ")~pos(" "sel"="); if p > 0 then return self~measureAnswers~substr(p + sel~length + 1)~word(1)
  if sel~left(3) == "set" & sel~countStr(":") = 1 then if (" "self~measureAnswers" ")~pos(" "sel~substr(4, 1)~lower || sel~substr(5)~strip("T", ":") || "=") > 0 then return "void"
  if wordpos(sel, "setNamePrefix: setGivenName: setMiddleName: setFamilyName: setNameSuffix: setNickname: setPhoneticRepresentation: setItemFormatter: setReferenceDate: setCalendar:") > 0 then return "void"
  return self~nativeAnswer:super(sel)
::method callNative unguarded
  use strict arg cls, sel, r, args, ofClass
  if ofClass then do; if self~hasMethod("UNITS_" || cls) then if args~items = 0 then do; u = self~unitNamed(cls, sel); if u \== .nil then return u; end; end
  else if self~hasMethod("SLOTS_" || cls) then do; v = self~slot(self~sendWith("SLOTS_" || cls, .array~new), sel, r~v, args); if v \== .nil then return v; end
  return self~callNative:super(cls, sel, r, args, ofClass)
::method slot private unguarded
  use strict arg l, sel, o, args
  set = sel~left(3) == "set" & sel~right(1) == ":" & args~items = 1; n = sel; if set then n = sel~substr(4, 1)~lower || sel~substr(5)~strip("T", ":")
  p = (" "l" ")~pos(" "n"="); if p = 0 then return .nil; parse value l~substr(p + n~length + 1)~word(1) with t ":" def; self~slots(o)
  if \set then do
    if t == "copy" then return self~held2(o, n); if def == "" then def = 0; if o~data~hasIndex(n) then def = o~data[n]; if t == "bool" then return self~bool(def); return .OcV~new(t, def)
  end
  if t \== "copy" then do; self~changed(o); self~markTouched(o); if t == "bool" then o~data[n] = self~truth(args[1]); else o~data[n] = self~convert(args[1], t); return self~void; end
  v = args[1]~v; if v \== .nil then if self~isText(v) then v = self~strObj(self~text(v)); else if self~finds2(v~cls, "copyWithZone:") then do; self~putCopy(o, n, v); self~changed(o); self~markTouched(o); return self~void; end; self~put2(o, n, v); self~changed(o); self~markTouched(o); return self~void
::method slots private unguarded                       /* its data, made when it is first wanted */
  use strict arg o
  if \o~data~isA(.directory) then o~data = .directory~new; return o~data

/* ---- units ---- */
::method unitsForgotten unguarded
  expose units
  units = .directory~new
::method unitNamed private unguarded                      /* there is one of each */
  expose units
  use strict arg cls, sel
  if \var("units") then units = .directory~new; if units~hasIndex(cls sel) then return units[cls sel]
  do u over self~sendWith("UNITS_" || cls, .array~new)~makeArray("|")
    parse var u n s f c; if n \== sel then iterate; if c == "" then c = 0
    if sel == "stones" then self~note("UNIT_STONE", "Apple's table gives 0.157473 kg for a stone, which is a kilogram in stones; a stone is 6.35029 kg")
    k = self~create("NSUnitConverterLinear"); self~forGood(k); self~slots(k); k~data["f"] = self~figured(f); k~data["c"] = self~figured(c)
    o = self~create(cls); self~forGood(o); self~slots(o); t = self~newString(s~translate(" ", "_")); self~forGood(t); self~put2(o, "symbol", t); self~put2(o, "by", k); units[cls sel] = .OcV~new("@" || cls, o); return units[cls sel]
  end
  return .nil
::method figured private unguarded                     /* the double nearest to a decimal */
  use strict arg s
  return self~convert(.OcV~new("double", self~send(.OcV~new("@", self~strObj(s)), "doubleValue", .array~new)~v), "double")
::method xi_nsunit_initWithSymbol_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~refuse("TYPE", "initWithSymbol: is given nil, which its header does not allow"); self~slots(o); self~put2(o, "symbol", self~strObj(self~text(args[1]~v))); return self~selfAs(o)
::method xi_nsunit_symbol unguarded
  use strict arg o, args
  self~slots(o); return self~held2(o, "symbol")
::method xi_nsunit_copyWithZone_ unguarded              /* it cannot change */
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return self~selfAs(o)
::method xi_nsunit_copy unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return self~selfAs(o)
::method unitsAlike private unguarded
  use strict arg a, b
  if a == b then return .true; if \b~isA(.OcObject) then return .false; if a~cls \== b~cls | \a~data~isA(.directory) | \b~data~isA(.directory) then return .false
  if self~text(a~data["symbol"]) \== self~text(b~data["symbol"]) then return .false
  x = a~data["by"]; y = b~data["by"]; if x == y then return .true; if x == .nil | y == .nil then return .false
  if x~cls \== y~cls | x~cls~name \== "NSUnitConverterLinear" then return .false; return x~data["f"] = y~data["f"] & x~data["c"] = y~data["c"]
::method xi_nsunit_isEqual_ unguarded
  use strict arg o, args
  return self~bool(self~unitsAlike(o, args[1]~v))
::method xi_nsunit_hash unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o~data["symbol"]), "hash", .array~new)
::method xi_nsunit_description unguarded
  use strict arg o, args
  if o~data~isA(.directory) then if o~data~hasIndex("symbol") then return self~ns("<" || self~shownName(o)":" self~address(o) || ">" self~text(o~data["symbol"])); return self~ns("<" || self~shownName(o)":" self~address(o) || ">")
::method xi_nsdimension_initWithSymbol_converter_ unguarded
  use strict arg o, args
  r = self~xi_nsunit_initWithSymbol_(o, args); if args[2]~v == .nil then self~refuse("TYPE", "initWithSymbol:converter: is given nil, which its header does not allow"); self~put2(o, "by", args[2]~v); return r
::method xi_nsdimension_converter unguarded
  use strict arg o, args
  self~slots(o); return self~held2(o, "by")
::method unitFamily private unguarded                  /* NSUnitLength, or the class of one's own that says its base unit */
  use strict arg c
  if c == .nil then return .nil; do while c \== .nil; if self~hasMethod("UNITS_" || c~name) then return c; if \c~builtin then if c~cmeth~hasIndex("baseUnit") then return c; if c~name == "NSDimension" then return .nil; c = c~up; end; return .nil
::method xc_nsdimension_baseUnit unguarded
  use strict arg c, args
  f = self~unitFamily(c); if f == .nil then self~throwNew("NSInvalidArgumentException", "*** You must override baseUnit in your class" c~name "to define its base unit.")
  l = self~sendWith("UNITS_" || f~name, .array~new); return self~unitNamed(f~name, l~makeArray("|")[1]~word(1))
::method xi_nsunitconverter_baseUnitValueFromValue_ unguarded
  use strict arg o, args
  return .OcV~new("double", self~convert(args[1], "double"))
::method xi_nsunitconverter_valueFromBaseUnitValue_ unguarded
  use strict arg o, args
  return .OcV~new("double", self~convert(args[1], "double"))
::method xi_nsunitconverterlinear_initWithCoefficient_ unguarded
  use strict arg o, args
  self~slots(o); o~data["f"] = self~convert(args[1], "double"); o~data["c"] = 0; return self~selfAs(o)
::method xi_nsunitconverterlinear_initWithCoefficient_constant_ unguarded
  use strict arg o, args
  self~slots(o); o~data["f"] = self~convert(args[1], "double"); o~data["c"] = self~convert(args[2], "double"); return self~selfAs(o)
::method xi_nsunitconverterlinear_coefficient unguarded
  use strict arg o, args
  self~slots(o); f = 0; if o~data~hasIndex("f") then f = o~data["f"]; return .OcV~new("double", f)
::method xi_nsunitconverterlinear_constant unguarded
  use strict arg o, args
  self~slots(o); c = 0; if o~data~hasIndex("c") then c = o~data["c"]; return .OcV~new("double", c)
::method sum2 private unguarded                        /* a double from two, as the machine does it */
  use strict arg a, op, b
  return self~arith(op, .OcV~new("double", a), .OcV~new("double", b))~v
::method xi_nsunitconverterlinear_baseUnitValueFromValue_ unguarded
  use strict arg o, args
  return .OcV~new("double", self~sum2(self~sum2(self~convert(args[1], "double"), "*", self~xi_nsunitconverterlinear_coefficient(o, args)~v), "+", self~xi_nsunitconverterlinear_constant(o, args)~v))
::method xi_nsunitconverterlinear_valueFromBaseUnitValue_ unguarded
  use strict arg o, args
  return .OcV~new("double", self~sum2(self~sum2(self~convert(args[1], "double"), "-", self~xi_nsunitconverterlinear_constant(o, args)~v), "/", self~xi_nsunitconverterlinear_coefficient(o, args)~v))

/* ---- measurements ---- */
::method measured private unguarded
  use strict arg o, x, u
  self~slots(o); o~data["x"] = x; self~put2(o, "unit", u); return .OcV~new("@NSMeasurement", o)
::method xi_nsmeasurement_initWithDoubleValue_unit_ unguarded
  use strict arg o, args
  if args[2]~v == .nil then self~refuse("TYPE", "initWithDoubleValue:unit: is given nil, which its header does not allow"); return self~measured(o, self~convert(args[1], "double"), args[2]~v)
::method xi_nsmeasurement_doubleValue unguarded
  use strict arg o, args
  return .OcV~new("double", o~data["x"])
::method xi_nsmeasurement_unit unguarded
  use strict arg o, args
  return self~held2(o, "unit")
::method convertible private unguarded
  use strict arg a, b
  if self~unitsAlike(a, b) then return .true; f = self~unitFamily(a~cls); return f \== .nil & f == self~unitFamily(b~cls)
::method xi_nsmeasurement_canBeConvertedToUnit_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~refuse("TYPE", "canBeConvertedToUnit: is given nil, which its header does not allow"); return self~bool(self~convertible(o~data["unit"], args[1]~v))
::method inBase private unguarded
  use strict arg o
  return self~convert(self~send(self~send(.OcV~new("@", o~data["unit"]), "converter", .array~new), "baseUnitValueFromValue:", .array~of(.OcV~new("double", o~data["x"]))), "double")
::method xi_nsmeasurement_measurementByConvertingToUnit_ unguarded
  use strict arg o, args
  u = args[1]~v; a = o~data["unit"]; if u == .nil then self~refuse("TYPE", "measurementByConvertingToUnit: is given nil, which its header does not allow")
  if self~unitsAlike(a, u) then x = o~data["x"]
  else do
    if \self~convertible(a, u) then self~throwNew("NSInvalidArgumentException", "Attempt to convert measurement from" self~shownName(a) "to" self~shownName(u) || ", which are not units of one dimension")
    x = self~convert(self~send(self~send(args[1], "converter", .array~new), "valueFromBaseUnitValue:", .array~of(.OcV~new("double", self~inBase(o)))), "double")
  end
  return self~measured(self~boxFor("NSMeasurement"), x, u)
::method measureSum private unguarded                    /* in the same unit it stays in that, else it is told in the base unit */
  use strict arg o, b, op
  if b == .nil then self~refuse("TYPE", "a measurement is wanted and nil is given, which the header does not allow"); a = o~data["unit"]; u = b~data["unit"]
  if self~unitsAlike(a, u) then return self~measured(self~boxFor("NSMeasurement"), self~sum2(o~data["x"], op, b~data["x"]), a)
  if \self~convertible(a, u) then self~throwNew("NSInvalidArgumentException", "Attempt to add or subtract measurements in" self~shownName(a) "and" self~shownName(u) || ", which are not units of one dimension")
  return self~measured(self~boxFor("NSMeasurement"), self~sum2(self~inBase(o), op, self~inBase(b)), self~send(.OcV~new("#", a~cls), "baseUnit", .array~new)~v)
::method xi_nsmeasurement_measurementByAddingMeasurement_ unguarded
  use strict arg o, args
  return self~measureSum(o, args[1]~v, "+")
::method xi_nsmeasurement_measurementBySubtractingMeasurement_ unguarded
  use strict arg o, args
  return self~measureSum(o, args[1]~v, "-")
::method xi_nsmeasurement_copyWithZone_ unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return self~selfAs(o)
::method xi_nsmeasurement_copy unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return self~selfAs(o)
::method xi_nsmeasurement_isEqual_ unguarded             /* 1 km and 1000 m: compared in the base unit */
  use strict arg o, args
  b = args[1]~v; if \self~kindOf(b, "NSMeasurement") then return self~bool(.false); u = o~data["unit"]; w = b~data["unit"]
  if self~unitsAlike(u, w) then return self~bool(o~data["x"] = b~data["x"]); if \self~convertible(u, w) then return self~bool(.false); return self~bool(self~inBase(o) = self~inBase(b))
::method xi_nsmeasurement_hash unguarded
  use strict arg o, args
  x = o~data["x"]; if self~unitFamily(o~data["unit"]~cls) \== .nil then x = self~inBase(o); return self~send(self~numberOf("double", x), "hash", .array~new)
::method xi_nsmeasurement_description unguarded
  use strict arg o, args
  return self~ns("<NSMeasurement:" self~address(o) || "> value:" self~plainDouble(o~data["x"]) "unit:" self~text(o~data["unit"]~data["symbol"]))
::method plainDouble private unguarded
  use strict arg x
  return self~text(self~formatted2("%f", x))
::method formatted2 private unguarded
  use strict arg f, x
  return self~send(.OcV~new("#", self~classNamed("NSString")), "stringWithFormat:", .array~of(self~ns(f), .OcV~new("double", x)))~v

/* ---- the text of measurements ---- */
::method inFigures private unguarded                   /* 1,234.568 */
  use strict arg o, x
  if self~slots(o)~hasIndex("figures") then f = o~data["figures"]; else do; f = self~create("NSNumberFormatter"); self~fresh(f); self~send(.OcV~new("@NSNumberFormatter", f), "init", .array~new); self~send(.OcV~new("@", f), "setNumberStyle:", .array~of(.OcV~new("ulong", 1))); self~put2(o, "figures", f); end
  return self~text(self~send(.OcV~new("@", f), "stringFromNumber:", .array~of(self~numberOf("double", x)))~v)
::method figuresOf private unguarded
  use strict arg o
  self~inFigures(o, 0); return self~held2(o, "figures")
::method setFigures private unguarded
  use strict arg o, args
  self~slots(o); v = args[1]~v; if v \== .nil then self~put2(o, "figures", v); else if o~data~hasIndex("figures") then do; self~put2(o, "figures", .nil); o~data~remove("figures"); end; return self~void
::constant sizes_nslengthformatter "8 mm millimeter|9 cm centimeter|11 m meter|14 km kilometer|1281 in inch|1282 ft foot|1283 yd yard|1284 mi mile"
::constant sizes_nsmassformatter "11 g gram|14 kg kilogram|1537 oz ounce|1538 lb pound|1539 st stone"
::constant sizes_nsenergyformatter "11 J joule|14 kJ kilojoule|1793 cal calorie|1794 kcal kilocalorie"
::method sizeName private unguarded
  use strict arg o, x, unit
  c = o~cls; do while \c~builtin; c = c~up; end; style = 2; if self~slots(o)~hasIndex("unitStyle") then style = o~data["unitStyle"]; if style = 0 then style = 2
  do s over self~sendWith("SIZES_" || c~name, .array~new)~makeArray("|")
    parse var s n short long; if n \= unit then iterate
    if style = 1 then self~refuse("NOT_HERE", "the short style of" self~article(c~name) || ": its signs differ from the medium ones, and I know no page that lists them")
    if o~data~hasIndex("forFoodEnergyUse") then if o~data["forFoodEnergyUse"] & unit > 1792 then self~refuse("NOT_HERE", "calories of food in words")
    if style = 2 then return short; if x = 1 then return long; if long == "foot" then return "feet"; if long == "inch" then return "inches"; return long || "s"
  end
  self~refuse("ARGUMENTS", unit "is not a unit of" self~article(c~name))
::method sized3 private unguarded
  use strict arg o, args
  x = self~convert(args[1], "double"); return self~ns(self~inFigures(o, x) self~sizeName(o, x, self~convert(args[2], "long")))
::method byRegion private unguarded
  use strict arg o, sel
  self~refuse("NOT_HERE", sel "chooses the unit by the region set on the machine, metres or feet; stringFromValue:unit: does not")
::method xi_nslengthformatter_stringFromValue_unit_ unguarded
  use strict arg o, args
  return self~sized3(o, args)
::method xi_nsmassformatter_stringFromValue_unit_ unguarded
  use strict arg o, args
  return self~sized3(o, args)
::method xi_nsenergyformatter_stringFromValue_unit_ unguarded
  use strict arg o, args
  return self~sized3(o, args)
::method xi_nslengthformatter_unitStringFromValue_unit_ unguarded
  use strict arg o, args
  return self~ns(self~sizeName(o, self~convert(args[1], "double"), self~convert(args[2], "long")))
::method xi_nsmassformatter_unitStringFromValue_unit_ unguarded
  use strict arg o, args
  return self~ns(self~sizeName(o, self~convert(args[1], "double"), self~convert(args[2], "long")))
::method xi_nsenergyformatter_unitStringFromValue_unit_ unguarded
  use strict arg o, args
  return self~ns(self~sizeName(o, self~convert(args[1], "double"), self~convert(args[2], "long")))
::method xi_nslengthformatter_stringFromMeters_ unguarded
  use strict arg o, args
  self~byRegion(o, "stringFromMeters:")
::method xi_nsmassformatter_stringFromKilograms_ unguarded
  use strict arg o, args
  self~byRegion(o, "stringFromKilograms:")
::method xi_nsenergyformatter_stringFromJoules_ unguarded
  use strict arg o, args
  self~byRegion(o, "stringFromJoules:")
::method xi_nslengthformatter_numberFormatter unguarded
  use strict arg o, args
  return self~figuresOf(o)
::method xi_nsmassformatter_numberFormatter unguarded
  use strict arg o, args
  return self~figuresOf(o)
::method xi_nsenergyformatter_numberFormatter unguarded
  use strict arg o, args
  return self~figuresOf(o)
::method xi_nsmeasurementformatter_numberFormatter unguarded
  use strict arg o, args
  return self~figuresOf(o)
::method xi_nslengthformatter_setNumberFormatter_ unguarded
  use strict arg o, args
  return self~setFigures(o, args)
::method xi_nsmassformatter_setNumberFormatter_ unguarded
  use strict arg o, args
  return self~setFigures(o, args)
::method xi_nsenergyformatter_setNumberFormatter_ unguarded
  use strict arg o, args
  return self~setFigures(o, args)
::method xi_nsmeasurementformatter_setNumberFormatter_ unguarded
  use strict arg o, args
  return self~setFigures(o, args)
::method xi_nslengthformatter_isForPersonHeightUse unguarded
  use strict arg o, args
  self~slots(o); return self~flagAt(o, "forPersonHeightUse")
::method xi_nsmassformatter_isForPersonMassUse unguarded
  use strict arg o, args
  self~slots(o); return self~flagAt(o, "forPersonMassUse")
::method xi_nsenergyformatter_isForFoodEnergyUse unguarded
  use strict arg o, args
  self~slots(o); return self~flagAt(o, "forFoodEnergyUse")
/* units that are written as their symbol in American English */
::constant plainSymbols "km m cm mm in ft yd mi kg g mg oz lb hr min sec km/h m/s mph kn L mL kJ J kWh kW W MW GW °C °F K"
::method xi_nsmeasurementformatter_stringFromMeasurement_ unguarded
  use strict arg o, args
  m = args[1]~v; opt = 0; if self~slots(o)~hasIndex("unitOptions") then opt = o~data["unitOptions"]; style = 2; if o~data~hasIndex("unitStyle") then style = o~data["unitStyle"]
  if opt // 2 = 0 then self~refuse("NOT_HERE", "stringFromMeasurement: without NSMeasurementFormatterUnitOptionsProvidedUnit: the unit it chooses depends on the region set on the machine")
  if style \= 2 then self~refuse("NOT_HERE", "stringFromMeasurement: in the short or long style"); self~english(o, "NSMeasurementFormatter")
  s = self~text(m~data["unit"]~data["symbol"]); if self~hasMethod("UNITS_" || m~data["unit"]~cls~name) then if wordpos(s, self~plainSymbols) = 0 then self~refuse("NOT_HERE", "how a measurement in" s "is written")
  x = self~inFigures(o, m~data["x"]); if s == "hr" | s == "min" | s == "sec" then return self~ns(x s); if s~left(2) == "c2b0"x then return self~ns(x || s); return self~ns(x s)
::method xi_nsmeasurementformatter_stringFromUnit_ unguarded
  use strict arg o, args
  s = self~text(args[1]~v~data["symbol"]); if wordpos(s, self~plainSymbols) = 0 then self~refuse("NOT_HERE", "how the unit" s "is written"); return self~ns(s)

/* ---- the language of the text ---- */
::method english private unguarded
  use strict arg o, what
  id = "en_US"; if self~slots(o)~hasIndex("tongue") then id = self~text(self~send(.OcV~new("@", o~data["tongue"]), "localeIdentifier", .array~new)~v); if id~left(2) \== "en" then self~refuse("NOT_HERE", self~article(what) "in the language" id); return id
::method tongueOf private unguarded
  use strict arg o
  if self~slots(o)~hasIndex("tongue") then return self~held2(o, "tongue"); return self~send(.OcV~new("#", self~classNamed("NSLocale")), "currentLocale", .array~new)
::method setTongue private unguarded
  use strict arg o, args
  self~slots(o); self~put2(o, "tongue", args[1]~v); return self~void
::method xi_nslistformatter_locale unguarded
  use strict arg o, args
  return self~tongueOf(o)
::method xi_nslistformatter_setLocale_ unguarded
  use strict arg o, args
  return self~setTongue(o, args)
::method xi_nsrelativedatetimeformatter_locale unguarded
  use strict arg o, args
  return self~tongueOf(o)
::method xi_nsrelativedatetimeformatter_setLocale_ unguarded
  use strict arg o, args
  return self~setTongue(o, args)
::method xi_nsmeasurementformatter_locale unguarded
  use strict arg o, args
  return self~tongueOf(o)
::method xi_nsmeasurementformatter_setLocale_ unguarded
  use strict arg o, args
  return self~setTongue(o, args)

/* ---- lists: a, b, and c ---- */
::method wordList private unguarded
  use strict arg l, id
  n = l~items; if n = 0 then return ""; if n = 1 then return l[1]; if n = 2 then return l[1] "and" l[2]
  s = l[1]; do i = 2 to n - 1; s = s || "," l[i]; end; c = ","; if id~pos("GB") + id~pos("AU") + id~pos("IE") + id~pos("NZ") > 0 then c = ""; return s || c "and" l[n]
::method xc_nslistformatter_localizedStringByJoiningStrings_ unguarded
  use strict arg c, args
  l = .array~new; do x over self~itemsOf(args[1]); l~append(self~text(x)); end; return self~ns(self~wordList(l, "en_US"))
::method xi_nslistformatter_stringFromItems_ unguarded
  use strict arg o, args
  id = self~english(o, "NSListFormatter"); l = .array~new; f = .nil; if o~data~hasIndex("itemFormatter") then f = o~data["itemFormatter"]
  do x over self~itemsOf(args[1])
    if f \== .nil then do; t = self~send(.OcV~new("@", f), "stringForObjectValue:", .array~of(.OcV~new("@", x)))~v; if t \== .nil then do; l~append(self~text(t)); iterate; end; end
    l~append(self~plain(x))
  end
  return self~ns(self~wordList(l, id))
::method xi_nslistformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSArray") then return .OcV~new("@NSString", .nil); return self~xi_nslistformatter_stringFromItems_(o, args)

/* ---- in 5 minutes, 2 hours ago ---- */
::method xi_nsrelativedatetimeformatter_localizedStringFromTimeInterval_ unguarded
  use strict arg o, args
  return self~ns(self~spanWords(o, self~convert(args[1], "double")))
::method xi_nsrelativedatetimeformatter_localizedStringForDate_relativeToDate_ unguarded
  use strict arg o, args
  return self~ns(self~spanWords(o, args[1]~v~data~v - args[2]~v~data~v))
::method spanWords private unguarded
  use strict arg o, s
  self~english(o, "NSRelativeDateTimeFormatter"); if o~data~hasIndex("unitsStyle") then if o~data["unitsStyle"] \= 0 then self~refuse("NOT_HERE", "spans of time in words other than in full")
  if o~data~hasIndex("dateTimeStyle") then if o~data["dateTimeStyle"] \= 0 then self~refuse("NOT_HERE", "yesterday and tomorrow in words: only the numeric style is here")
  a = abs(s); if a >= 2419200 then self~refuse("NOT_HERE", "months and years between two dates in words")
  select; when a < 60 then do; n = a; u = "second"; end; when a < 3600 then do; n = a / 60; u = "minute"; end; when a < 86400 then do; n = a / 3600; u = "hour"; end; when a < 604800 then do; n = a / 86400; u = "day"; end; otherwise do; n = a / 604800; u = "week"; end; end
  n = n~trunc; if n \= 1 then u = u || "s"; if s < 0 then return n u "ago"; return "in" n u

/* ---- the name of a person ---- */
::constant nameParts "namePrefix givenName middleName familyName nameSuffix nickname phoneticRepresentation"
::method xi_nspersonnamecomponents_copyWithZone_ unguarded
  use strict arg o, args
  n = self~create("NSPersonNameComponents"); self~slots(n); self~slots(o); do k over self~nameParts~makeArray(" "); if o~data~hasIndex(k) then self~put2(n, k, o~data[k]); end; return self~owned(n, "@NSPersonNameComponents")
::method xi_nspersonnamecomponents_copy unguarded
  use strict arg o, args
  return self~xi_nspersonnamecomponents_copyWithZone_(o, args)
::method namePart private unguarded
  use strict arg o, k
  if self~slots(o)~hasIndex(k) then if o~data[k] \== .nil then if self~isText(o~data[k]) then return self~text(o~data[k]); return ""
::method xi_nspersonnamecomponents_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSPersonNameComponents") then return self~bool(.false); do k over self~nameParts~makeArray(" "); if self~namePart(o, k) \== self~namePart(args[1]~v, k) then return self~bool(.false); end; return self~bool(.true)
::method xi_nspersonnamecomponents_hash unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", self~strObj(self~namePart(o, "familyName") || self~namePart(o, "givenName"))), "hash", .array~new)
::method xi_nspersonnamecomponents_description unguarded
  use strict arg o, args
  s = "<NSPersonNameComponents:" self~address(o) || "> {"; do k over self~nameParts~makeArray(" "); v = self~namePart(o, k); if v == "" then v = "(null)"; if k \== "namePrefix" then s = s || ","; s = s k "=" v; end; return self~ns(s "}")
::method nameText private unguarded
  use strict arg o, style
  g = self~namePart(o, "givenName"); f = self~namePart(o, "familyName")
  if (g || f)~verify(xrange("00"x, "7f"x)) > 0 then self~refuse("NOT_HERE", "a name written in other than ASCII letters: the order of its parts depends on the script")
  select case style
    when 0, 2 then return (g f)~strip
    when 3 then return (self~namePart(o, "namePrefix") g self~namePart(o, "middleName") f self~namePart(o, "nameSuffix"))~space
    when 4 then return g~left(1) || f~left(1)
    otherwise self~refuse("NOT_HERE", "the short style of a name: it depends on the settings of the machine")
  end
::method xc_nspersonnamecomponentsformatter_localizedStringFromPersonNameComponents_style_options_ unguarded
  use strict arg c, args
  return self~ns(self~nameText(args[1]~v, self~convert(args[2], "long")))
::method xi_nspersonnamecomponentsformatter_stringFromPersonNameComponents_ unguarded
  use strict arg o, args
  s = 0; if self~slots(o)~hasIndex("style") then s = o~data["style"]; return self~ns(self~nameText(args[1]~v, s))
::method xi_nspersonnamecomponentsformatter_isPhonetic unguarded
  use strict arg o, args
  self~slots(o); return self~flagAt(o, "phonetic")

/* ---- transformers of values ---- */
::method transformers private unguarded
  expose makers
  if \var("makers") then do
    makers = .directory~new; do n over .array~of("NSNegateBoolean", "NSIsNil", "NSIsNotNil"); o = self~create("_" || n || "Transformer"); self~forGood(o); makers[n] = o; end
  end
  return makers
::method xc_nsvaluetransformer_valueTransformerForName_ unguarded
  use strict arg c, args
  n = self~text(args[1]~v); t = self~transformers; if t~hasIndex(n) then return .OcV~new("@NSValueTransformer", t[n])
  if n~pos("Unarchive") > 0 then self~refuse("NOT_HERE", "the transformer" n)
  k = self~xs_NSClassFromString2(n); if k == .nil then return .OcV~new("@NSValueTransformer", .nil); u = k; do while u \== .nil; if u~name == "NSValueTransformer" then leave; u = u~up; end; if u == .nil | k~name == "NSValueTransformer" then return .OcV~new("@NSValueTransformer", .nil)
  o = self~send(self~send(.OcV~new("#", k), "alloc", .array~new), "init", .array~new)~v; self~forGood(o); t[n] = o; return .OcV~new("@NSValueTransformer", o)
::method xs_NSClassFromString2 private unguarded
  use strict arg n
  return self~callC("NSClassFromString", .array~of(.OcN~new("ready", 0, self~ns(n))))~v
::method xc_nsvaluetransformer_setValueTransformer_forName_ unguarded
  use strict arg c, args
  t = self~transformers; n = self~text(args[2]~v); if args[1]~v == .nil then t~remove(n); else do; self~forGood(args[1]~v); t[n] = args[1]~v; end; return self~void
::method xc_nsvaluetransformer_valueTransformerNames unguarded
  use strict arg c, args
  return self~textsOf(self~transformers~allIndexes~sort)
::method xc_nsvaluetransformer_allowsReverseTransformation unguarded
  use strict arg c, args
  return self~bool(c~name~pos("IsN") = 0)
::method xc_nsvaluetransformer_transformedValueClass unguarded
  use strict arg c, args
  if c~name~left(1) == "_" then return .OcV~new("#", self~classNamed("NSNumber")); self~refuse("NOT_HERE", "transformedValueClass of" c~name || ": a transformer of one's own must write it")
::method xi_nsvaluetransformer_transformedValue_ unguarded
  use strict arg o, args
  v = args[1]~v
  select case o~cls~name
    when "_NSIsNilTransformer" then return self~numberOf("bool", v == .nil)
    when "_NSIsNotNilTransformer" then return self~numberOf("bool", v \== .nil)
    when "_NSNegateBooleanTransformer" then do; if v == .nil then return self~numberOf("bool", 1); return self~numberOf("bool", \self~truth(self~send(args[1], "boolValue", .array~new))); end
    otherwise self~refuse("NOT_HERE", "transformedValue: of" o~cls~name || ": a transformer of one's own must write it")
  end
::method xi_nsvaluetransformer_reverseTransformedValue_ unguarded
  use strict arg o, args
  if \self~truth(self~send(.OcV~new("#", o~cls), "allowsReverseTransformation", .array~new)) then self~throwNew("NSInvalidArgumentException", "*** -[" || o~cls~name "reverseTransformedValue:]: this transformer does not allow reverse transformation")
  return self~send(.OcV~new("@", o), "transformedValue:", args)

/* ---- a formatter of one's own ---- */
::method xi_nsformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  self~throwNew("NSInvalidArgumentException", "*** -stringForObjectValue: only defined for abstract class.  Define -[" || o~cls~name "stringForObjectValue:]!")
::method xi_nsformatter_getObjectValue_forString_errorDescription_ unguarded
  use strict arg o, args
  self~throwNew("NSInvalidArgumentException", "*** -getObjectValue:forString:errorDescription: only defined for abstract class.  Define -[" || o~cls~name "getObjectValue:forString:errorDescription:]!")
::method xi_nsformatter_editingStringForObjectValue_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "stringForObjectValue:", args)

/* ---- a sort descriptor by itself ---- */
::method xi_nssortdescriptor_compareObject_toObject_ unguarded
  use strict arg o, args
  k = .array~of(.OcV~new("@NSString", o~data["key"])); x = self~send(args[1], "valueForKeyPath:", k); y = self~send(args[2], "valueForKeyPath:", k)
  if x~v == .nil | y~v == .nil then c = (y~v == .nil) - (x~v == .nil); else c = self~byOne(o, x, y); if \o~data["up"] then c = -c; return .OcV~new("long", c)
::method xi_nssortdescriptor_reversedSortDescriptor unguarded
  use strict arg o, args
  n = self~create("NSSortDescriptor"); self~fresh(n); r = self~described(n, o~data["key"], \o~data["up"], o~data["sel"]); if o~data~hasIndex("by") then self~put2(n, "by", o~data["by"]); return r
::method xi_nssortdescriptor_selector unguarded
  use strict arg o, args
  return .OcV~new(":", o~data["sel"])
::method xi_nssortdescriptor_copyWithZone_ unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return self~selfAs(o)
::method xi_nssortdescriptor_copy unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return self~selfAs(o)
::method xi_nsattributedstring_init unguarded
  use strict arg o, args
  return self~xi_nsattributedstring_initWithString_(o, .array~of(self~ns("")))

/* ---- decimal numbers: behaviours, and NaN ---- */
::method behaviour private unguarded                   /* the one given, or the default: rounding mode and scale */
  expose usualWay
  use strict arg b
  if b == .nil then do; if \var("usualWay") then do; usualWay = self~create("NSDecimalNumberHandler"); self~forGood(usualWay); self~handled(usualWay, 0, 32767, 0, 1, 1, 1); end; return usualWay; end; return b
::method handled private unguarded
  use strict arg o, mode, scale, exact, over, under, zero
  self~slots(o); d = o~data; d["mode"] = mode; d["scale"] = scale; d["raise"] = .array~of(exact, under, over, zero); return .OcV~new("@NSDecimalNumberHandler", o)
::method xc_nsdecimalnumberhandler_defaultDecimalNumberHandler unguarded
  use strict arg c, args
  return .OcV~new("@NSDecimalNumberHandler", self~behaviour(.nil))
::method xi_nsdecimalnumberhandler_initWithRoundingMode_scale_raiseOnExactness_raiseOnOverflow_raiseOnUnderflow_raiseOnDivideByZero_ unguarded
  use strict arg o, args
  return self~handled(o, self~convert(args[1], "ulong"), self~convert(args[2], "short"), self~truth(args[3]), self~truth(args[4]), self~truth(args[5]), self~truth(args[6]))
::method xc_nsdecimalnumberhandler_decimalNumberHandlerWithRoundingMode_scale_raiseOnExactness_raiseOnOverflow_raiseOnUnderflow_raiseOnDivideByZero_ unguarded
  use strict arg c, args
  return self~xi_nsdecimalnumberhandler_initWithRoundingMode_scale_raiseOnExactness_raiseOnOverflow_raiseOnUnderflow_raiseOnDivideByZero_(self~boxFor(c~name), args)
::method xi_nsdecimalnumberhandler_roundingMode unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["mode"])
::method xi_nsdecimalnumberhandler_scale unguarded
  use strict arg o, args
  return .OcV~new("short", o~data["scale"])
::method xi_nsdecimalnumberhandler_exceptionDuringOperation_error_leftOperand_rightOperand_ unguarded
  use strict arg o, args
  e = self~convert(args[2], "ulong"); if e = 0 then return .OcV~new("@NSDecimalNumber", .nil); w = word("exactness underflow overflow divide_by_zero", e); if \o~data["raise"][e] then do; if e = 1 | e = 2 then return .OcV~new("@NSDecimalNumber", .nil); return self~decimalNaN; end
  self~throwNew("NSDecimalNumber" || word("Exactness Underflow Overflow DivideByZero", e) || "Exception", "NSDecimalNumber" w~translate(" ", "_") "exception")
::method decimalNaN private unguarded
  o = self~boxFor("NSDecimalNumber"); o~data["n"] = "NaN"; return .OcV~new("@NSDecimalNumber", o)
::method reckoned private unguarded                    /* one sum with its behaviour */
  use strict arg o, op, x, b, sel
  numeric digits 120; a = o~data["n"]; if x~isA(.OcObject) then n = self~decOf(x); else n = x; if x == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSDecimalNumber" sel || "]: nil argument"); w = self~behaviour(b); e = 0
  if a == "NaN" | n == "NaN" then return self~decimalNaN
  select case op
    when "+" then v = a + n; when "-" then v = a - n; when "*" then v = a * n; when "^" then v = a ** n; when "s" then v = a * 10 ** n; when "r" then v = a
    otherwise do; if n = 0 then return self~reckonedBad(w, sel, 4, o, x); numeric digits 60; v = a / n; end
  end
  numeric digits 38; short = v + 0; numeric digits 120; if short \= v then e = 1; v = short; if v = 0 then v = 0; if abs(v) >= 1E166 then return self~reckonedBad(w, sel, 3, o, x); if v \= 0 & abs(v) < 1E-128 then return self~reckonedBad(w, sel, 2, o, x)
  v = v~format(, , 0); r = .OcV~new("@", w); scale = self~convert(self~send(r, "scale", .array~new), "long"); mode = self~convert(self~send(r, "roundingMode", .array~new), "long"); if scale \= 32767 then v = self~rounded2(v, scale, mode)
  if e = 1 then do; y = self~reckonedBad(w, sel, 1, o, x)~v; if y \== .nil then return .OcV~new("@NSDecimalNumber", y); end
  return self~decimal(v)
::method reckonedBad private unguarded
  use strict arg w, sel, e, o, x
  if \x~isA(.OcObject) then x = .nil; if e = 1 & w~cls~builtin then if \w~data["raise"][1] then return .OcV~new("@", .nil)
  y = self~send(.OcV~new("@", w), "exceptionDuringOperation:error:leftOperand:rightOperand:", .array~of(.OcV~new(":", sel), .OcV~new("ulong", e), .OcV~new("@", o), .OcV~new("@", x)))
  if y~v == .nil & e > 1 then do; if e = 2 then return self~decimal(0); return self~decimalNaN; end; return y
::method rounded2 private unguarded                    /* 0 plain, 1 down, 2 up, 3 to the even one */
  use strict arg v, scale, mode
  numeric digits 200; m = v * 10 ** scale; i = m % 1; r = abs(m - i); if r = 0 then return v
  s = 1; if v < 0 then s = -1; more = .false
  select case mode; when 0 then more = r >= 0.5; when 1 then more = s < 0; when 2 then more = s > 0; when 3 then more = r > 0.5 | (r = 0.5 & i // 2 \= 0); otherwise self~refuse("ARGUMENTS", mode "is not a rounding mode"); end
  if more then i = i + s; return (i / 10 ** scale)~format(, , 0)
::method xi_nsdecimalnumber_decimalNumberByAdding_ unguarded
  use strict arg o, args
  return self~reckoned(o, "+", args[1]~v, self~usualBehaviour, "decimalNumberByAdding:")
::method xi_nsdecimalnumber_decimalNumberByAdding_withBehavior_ unguarded
  use strict arg o, args
  return self~reckoned(o, "+", args[1]~v, args[2]~v, "decimalNumberByAdding:withBehavior:")
::method xi_nsdecimalnumber_decimalNumberBySubtracting_ unguarded
  use strict arg o, args
  return self~reckoned(o, "-", args[1]~v, self~usualBehaviour, "decimalNumberBySubtracting:")
::method xi_nsdecimalnumber_decimalNumberBySubtracting_withBehavior_ unguarded
  use strict arg o, args
  return self~reckoned(o, "-", args[1]~v, args[2]~v, "decimalNumberBySubtracting:withBehavior:")
::method xi_nsdecimalnumber_decimalNumberByMultiplyingBy_ unguarded
  use strict arg o, args
  return self~reckoned(o, "*", args[1]~v, self~usualBehaviour, "decimalNumberByMultiplyingBy:")
::method xi_nsdecimalnumber_decimalNumberByMultiplyingBy_withBehavior_ unguarded
  use strict arg o, args
  return self~reckoned(o, "*", args[1]~v, args[2]~v, "decimalNumberByMultiplyingBy:withBehavior:")
::method xi_nsdecimalnumber_decimalNumberByDividingBy_ unguarded
  use strict arg o, args
  return self~reckoned(o, "/", args[1]~v, self~usualBehaviour, "decimalNumberByDividingBy:")
::method xi_nsdecimalnumber_decimalNumberByDividingBy_withBehavior_ unguarded
  use strict arg o, args
  return self~reckoned(o, "/", args[1]~v, args[2]~v, "decimalNumberByDividingBy:withBehavior:")
::method xi_nsdecimalnumber_decimalNumberByRaisingToPower_ unguarded
  use strict arg o, args
  return self~reckoned(o, "^", self~convert(args[1], "ulong"), self~usualBehaviour, "decimalNumberByRaisingToPower:")
::method xi_nsdecimalnumber_decimalNumberByRaisingToPower_withBehavior_ unguarded
  use strict arg o, args
  return self~reckoned(o, "^", self~convert(args[1], "ulong"), args[2]~v, "decimalNumberByRaisingToPower:withBehavior:")
::method xi_nsdecimalnumber_decimalNumberByMultiplyingByPowerOf10_ unguarded
  use strict arg o, args
  return self~reckoned(o, "s", self~convert(args[1], "short"), self~usualBehaviour, "decimalNumberByMultiplyingByPowerOf10:")
::method xi_nsdecimalnumber_decimalNumberByMultiplyingByPowerOf10_withBehavior_ unguarded
  use strict arg o, args
  return self~reckoned(o, "s", self~convert(args[1], "short"), args[2]~v, "decimalNumberByMultiplyingByPowerOf10:withBehavior:")
::method xi_nsdecimalnumber_decimalNumberByRoundingAccordingToBehavior_ unguarded
  use strict arg o, args
  return self~reckoned(o, "r", 0, args[1]~v, "decimalNumberByRoundingAccordingToBehavior:")
::method usualBehaviour private unguarded
  expose chosen
  if var("chosen") then return chosen; return .nil
::method xc_nsdecimalnumber_defaultBehavior unguarded
  use strict arg c, args
  return .OcV~new("@NSDecimalNumberHandler", self~behaviour(self~usualBehaviour))
::method xc_nsdecimalnumber_setDefaultBehavior_ unguarded
  expose chosen
  use strict arg c, args
  chosen = args[1]~v; if chosen~isA(.OcObject) then self~forGood(chosen); return self~void
::method decimalRead private unguarded                 /* the number a text begins with, or NaN */
  use strict arg s
  s = s~strip("L"); w = ""; seen = .false; do i = 1 to s~length; c = s~subchar(i); if "0123456789"~pos(c) > 0 then seen = .true; else if "+-"~pos(c) > 0 & (w == "" | (w~right(1)~upper == "E" & w~length > 1)) then nop; else if c == "." & w~pos(".") = 0 & w~upper~pos("E") = 0 then nop; else if c~upper == "E" & seen & w~upper~pos("E") = 0 then nop; else leave; w = w || c; end
  do while w \== "" & \w~datatype("N"); w = w~left(w~length - 1); end
  if w \== s~strip("T") then self~note("DECIMAL_TEXT", "the text" s "is a number only in part: what stands before the rest is taken, and NaN when that is nothing"); if w == "" then return self~decimalNaN; return self~decimal(w)
::method xc_nsdecimalnumber_decimalNumberWithString_ unguarded
  use strict arg c, args
  return self~decimalRead(self~needText(args, 1, "decimalNumberWithString:"))
::method xc_nsdecimalnumber_decimalNumberWithString_locale_ unguarded
  use strict arg c, args
  t = self~needText(args, 1, "decimalNumberWithString:locale:"); l = args[2]~v; if l \== .nil then if self~kindOf(l, "NSLocale") then do; id = self~text(self~send(args[2], "localeIdentifier", .array~new)~v)~left(2); if id \== "en" then if wordpos(id, "de fr es it nl pt da nb sv fi pl ru tr") > 0 then t = t~translate(".", ","); else self~refuse("NOT_HERE", "the decimal separator of the language" id); end; else self~refuse("NOT_HERE", "a dictionary as the locale of a number"); return self~decimalRead(t)
::method xi_nsdecimalnumber_initWithString_ unguarded
  use strict arg o, args
  v = self~xc_nsdecimalnumber_decimalNumberWithString_(.nil, args)~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xi_nsdecimalnumber_initWithString_locale_ unguarded
  use strict arg o, args
  v = self~xc_nsdecimalnumber_decimalNumberWithString_locale_(.nil, args)~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_decimalNumberWithMantissa_exponent_isNegative_ unguarded
  use strict arg c, args
  numeric digits 200; v = self~convert(args[1], "ulong") * 10 ** self~convert(args[2], "short"); if self~truth(args[3]) then v = -v; return self~decimal(v~format(, , 0))
::method xi_nsdecimalnumber_initWithMantissa_exponent_isNegative_ unguarded
  use strict arg o, args
  v = self~xc_nsdecimalnumber_decimalNumberWithMantissa_exponent_isNegative_(.nil, args)~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_notANumber unguarded
  use strict arg c, args
  return self~decimalNaN
::method xc_nsdecimalnumber_maximumDecimalNumber unguarded
  use strict arg c, args
  numeric digits 200; return self~decimal((340282366920938463463374607431768211455 * 10 ** 127)~format(, , 0))
::method xc_nsdecimalnumber_minimumDecimalNumber unguarded
  use strict arg c, args
  numeric digits 200; return self~decimal((-340282366920938463463374607431768211455 * 10 ** 127)~format(, , 0))
::method xi_nsdecimalnumber_compare_ unguarded
  use strict arg o, args
  a = o~data["n"]; b = self~decOf(args[1]~v); if a == "NaN" | b == "NaN" then return .OcV~new("long", (a \== "NaN") - (b \== "NaN")); numeric digits 200; return .OcV~new("long", (a - b)~sign)
::method xi_nsdecimalnumber_isEqualToNumber_ unguarded
  use strict arg o, args
  a = o~data["n"]; b = self~decOf(args[1]~v); if a == "NaN" | b == "NaN" then return self~bool(a == b); return self~bool(self~xi_nsdecimalnumber_compare_(o, args)~v = 0)
::method xi_nsdecimalnumber_hash unguarded
  use strict arg o, args
  if o~data["n"] == "NaN" then return .OcV~new("ulong", 0); return self~xi_nsdecimalnumber_hash:super(o, args)
::method xi_nsdecimalnumber_doubleValue unguarded
  use strict arg o, args
  if o~data["n"] == "NaN" then return self~callC("nan", .array~of(.OcN~new("ready", 0, .OcV~new("cstr", "")))); return self~xi_nsdecimalnumber_doubleValue:super(o, args)
::method xi_nsdecimalnumber_descriptionWithLocale_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then if self~text(self~send(args[1], "localeIdentifier", .array~new)~v)~left(2) \== "en" then self~refuse("NOT_HERE", "a decimal number in the words of another language than English"); return self~ns(o~data["n"])
::method xi_nsdecimalnumber_boolValue unguarded
  use strict arg o, args
  return self~bool(o~data["n"] \= 0)
::method xi_nsdecimalnumber_longValue unguarded
  use strict arg o, args
  numeric digits 200; return .OcV~new("long", self~wrap(o~data["n"] % 1, "long"))
::method xi_nsdecimalnumber_longLongValue unguarded
  use strict arg o, args
  numeric digits 200; return .OcV~new("long", self~wrap(o~data["n"] % 1, "long"))
::method xi_nsdecimalnumber_unsignedIntegerValue unguarded
  use strict arg o, args
  numeric digits 200; return .OcV~new("ulong", self~wrap(o~data["n"] % 1, "ulong"))
::method xi_nsdecimalnumber_unsignedLongValue unguarded
  use strict arg o, args
  numeric digits 200; return .OcV~new("ulong", self~wrap(o~data["n"] % 1, "ulong"))
::method xi_nsdecimalnumber_copyWithZone_ unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithDouble_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "double"))
::method xi_nsdecimalnumber_initWithDouble_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "double"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithFloat_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "float"))
::method xi_nsdecimalnumber_initWithFloat_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "float"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithInt_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "int"))
::method xi_nsdecimalnumber_initWithInt_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "int"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithInteger_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "long"))
::method xi_nsdecimalnumber_initWithInteger_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "long"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithLong_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "long"))
::method xi_nsdecimalnumber_initWithLong_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "long"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithLongLong_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "long"))
::method xi_nsdecimalnumber_initWithLongLong_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "long"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithUnsignedInteger_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "ulong"))
::method xi_nsdecimalnumber_initWithUnsignedInteger_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "ulong"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithUnsignedInt_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "uint"))
::method xi_nsdecimalnumber_initWithUnsignedInt_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "uint"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_numberWithBool_ unguarded
  use strict arg c, args
  return self~decimal(self~decimalFrom(args[1], "bool"))
::method xi_nsdecimalnumber_initWithBool_ unguarded
  use strict arg o, args
  v = self~decimal(self~decimalFrom(args[1], "bool"))~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method decimalFrom private unguarded                 /* a double by its shortest digits */
  use strict arg v, t
  if t == "bool" then return self~truth(v); x = self~convert(v, t); if wordpos(t, "double float") = 0 then return x; if \x~datatype("N") then self~refuse("NOT_HERE", "an infinite double as a decimal number")
  numeric digits 60; return .OcFloat~shortest(x)~format(, , 0)
::method xi_nssortdescriptor_initWithKey_ascending_comparator_ unguarded
  use strict arg o, args
  r = self~described(o, args[1]~v, self~truth(args[2]), "compare:"); self~putCopy(o, "by", args[3]~v); return r
::method xc_nssortdescriptor_sortDescriptorWithKey_ascending_comparator_ unguarded
  use strict arg c, args
  o = self~create("NSSortDescriptor"); self~fresh(o); return self~xi_nssortdescriptor_initWithKey_ascending_comparator_(o, args)
::method xi_nssortdescriptor_comparator unguarded
  use strict arg o, args
  if o~data~hasIndex("by") then return self~held2(o, "by"); self~refuse("NOT_HERE", "comparator of a sort descriptor that was given a selector")

/* ---- what an object says of itself, as Apple has it ---- */
::method xi_nsdate_description unguarded               /* always in GMT, seconds cut off */
  use strict arg o, args
  t = self~clockOf(o~data~v~floor, 0); return self~ns(t[1]~right(max(4, t[1]~length), 0) || "-" || t[2]~right(2, 0) || "-" || t[3]~right(2, 0) t[4]~right(2, 0) || ":" || t[5]~right(2, 0) || ":" || t[6]~right(2, 0) "+0000")
::method addressSaid private unguarded
  use strict arg o
  self~note("ADDRESS", "the description of" self~article(o~cls~name) "holds its address: it is made up here, and differs from run to run elsewhere"); return self~address(o)
::method xi_nsindexset_description unguarded
  use strict arg o, args
  s = "<" || o~cls~name || ":" self~addressSaid(o) || ">"; l = o~data["at"]; if l~items = 0 then return self~ns(s || "(no indexes)")
  r = ""; n = 0; i = 1; do while i <= l~items; j = i; do while j < l~items; if l[j + 1] \= l[j] + 1 then leave; j = j + 1; end; w = l[i]; if j > i then w = w || "-" || l[j]; r = r w; n = n + 1; i = j + 1; end
  return self~ns(s || "[number of indexes:" l~items "(in" n "ranges), indexes: (" || r~strip || ")]")
::method xi_nsorderedset_description unguarded
  use strict arg o, args
  s = "{("; n = 0; do x over self~asArray(o)~v~data; n = n + 1; if n > 1 then s = s || ","; s = s || "0a"x || "    " || self~shown(x, 1); end; if n > 0 then s = s || "0a"x; return self~ns(s || ")}")
::method xi_nscountedset_description unguarded
  use strict arg o, args
  self~unordered(o, "an NSCountedSet"); s = "<NSCountedSet:" self~addressSaid(o) || "> ("; n = 0
  do x over self~walk(o); n = n + 1; if n > 1 then s = s || ", "; s = s || self~plain(x) "[" || self~send(.OcV~new("@", o), "countForObject:", .array~of(.OcV~new("@", x)))~v || "]"; end; return self~ns(s || ")")
::method xi_nsvalue_description unguarded
  use strict arg o, args
  k = o~data["kind"]; if wordpos(k~word(2), "point size rectangle") = 0 then return self~xi_nsvalue_description:super(o, args)
  w = word("Point Size Rect", wordpos(k~word(2), "point size rectangle")); return self~ns("NS" || w || ":" self~text(self~callC("NSStringFrom" || w, .array~of(.OcN~new("ready", 0, .OcV~new("{CG" || w || "}", o~data["v"][1]))))~v))
::method xi_nsnotification_description unguarded
  use strict arg o, args
  a = .OcV~new("@", o); s = "NSConcreteNotification" self~addressSaid(o) "{name =" self~plain(self~send(a, "name", .array~new)~v); x = self~send(a, "object", .array~new)~v; u = self~send(a, "userInfo", .array~new)~v
  if x \== .nil then s = s || "; object =" self~plain(x); if u \== .nil then s = s || "; userInfo =" self~plain(u); return self~ns(s || "}")
::method xi_nssortdescriptor_description unguarded
  use strict arg o, args
  w = "ascending"; if \o~data["up"] then w = "descending"; h = o~data["sel"]; if h == .nil then h = "(null)"; if o~data~hasIndex("by") then h = "block"; return self~ns("(" || self~keySaid(o) || "," w || "," h || ")")
::method xi_nsregularexpression_description unguarded
  use strict arg o, args
  a = .OcV~new("@", o); return self~ns("<NSRegularExpression:" self~addressSaid(o) || ">" self~text(self~send(a, "pattern", .array~new)~v) "0x" || self~send(a, "options", .array~new)~v~d2x~lower)
::method xi_nstextcheckingresult_description unguarded
  use strict arg o, args
  a = .OcV~new("@", o); r = self~send(a, "range", .array~new)~v; s = "<NSSimpleRegularExpressionCheckingResult:" self~addressSaid(o) || ">{" || r~cells["location"]~v || "," r~cells["length"]~v || "}"
  if \self~responds(o, "regularExpression") then return self~ns(s); x = self~send(a, "regularExpression", .array~new)~v; if x \== .nil then s = s || "{" || self~plain(x) || "}"; return self~ns(s)
::method xi_nsurlcomponents_description unguarded
  use strict arg o, args
  s = ""; do k over .array~of("scheme", "user", "password", "host", "port", "path", "query", "fragment"); v = "(null)"; if self~responds(o, k) then v = self~plain(self~send(.OcV~new("@", o), k, .array~new)~v); if s \== "" then s = s || ","; s = s k "=" v; end; return self~ns("<NSURLComponents" self~addressSaid(o) || "> {" || s~strip || "}")
/* these say more on a Mac than their address */
::constant tellMore "NSProgress NSOperationQueue NSThread NSDateComponents NSHashTable NSMapTable NSBundle NSCharacterSet NSCalendar NSLocale NSBlockOperation NSUUID NSPointerArray NSMethodSignature NSInvocation"
::method xi_nsobject_description unguarded
  use strict arg o, args
  if o~cls~builtin then if wordpos(o~cls~name, self~tellMore) > 0 then self~note("DESCRIPTION_SHORT", self~article(o~cls~name) "tells more of itself on a Mac than its address, which is all it says here"); return self~xi_nsobject_description:super(o, args)
