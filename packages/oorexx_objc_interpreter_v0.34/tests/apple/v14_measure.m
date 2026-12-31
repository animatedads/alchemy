#import <Foundation/Foundation.h>
@interface NSUnitLength (Own)
@property (class, readonly) NSUnitLength *leagues;
@end
@implementation NSUnitLength (Own)
+ (NSUnitLength *)leagues { return [[NSUnitLength alloc] initWithSymbol:@"leagues" converter:[[NSUnitConverterLinear alloc] initWithCoefficient:5556]]; }
@end
@interface Upper : NSValueTransformer
@end
@implementation Upper
+ (Class)transformedValueClass { return [NSString class]; }
+ (BOOL)allowsReverseTransformation { return NO; }
- (id)transformedValue:(id)v { return [v uppercaseString]; }
@end
int main(void) { @autoreleasepool {
  NSMeasurement *a = [[NSMeasurement alloc] initWithDoubleValue:106.4 unit:NSUnitLength.kilometers];
  NSMeasurement *b = [[NSMeasurement alloc] initWithDoubleValue:10 unit:[NSUnitLength miles]];
  NSMeasurement *c = [a measurementByAddingMeasurement:b];
  NSLog(@"%@ %g %@", @(c.doubleValue), c.doubleValue, c.unit.symbol);
  NSLog(@"%f", [[[NSMeasurement alloc] initWithDoubleValue:1 unit:NSUnitLength.miles] measurementByConvertingToUnit:NSUnitLength.feet].doubleValue);
  NSLog(@"%f %@", [[[NSMeasurement alloc] initWithDoubleValue:3 unit:NSUnitLength.leagues] measurementByConvertingToUnit:NSUnitLength.kilometers].doubleValue, NSUnitLength.baseUnit.symbol);
  NSMeasurement *t = [[NSMeasurement alloc] initWithDoubleValue:100 unit:NSUnitTemperature.celsius];
  NSLog(@"%.4f %d", [t measurementByConvertingToUnit:NSUnitTemperature.fahrenheit].doubleValue, [t canBeConvertedToUnit:NSUnitMass.grams]);
  @try { [t measurementByConvertingToUnit:(NSUnit *)NSUnitMass.grams]; } @catch (NSException *e) { NSLog(@"%@", e.name); }
  NSLog(@"%d %d", [a isEqual:[[NSMeasurement alloc] initWithDoubleValue:106400 unit:NSUnitLength.meters]], NSUnitLength.meters == [NSUnitLength meters]);
  NSMeasurementFormatter *f = [[NSMeasurementFormatter alloc] init]; f.unitOptions = NSMeasurementFormatterUnitOptionsProvidedUnit;
  NSLog(@"%@ %@", [f stringFromMeasurement:a], [f stringFromMeasurement:t]);
  NSLengthFormatter *l = [NSLengthFormatter new]; NSLog(@"%@", [l stringFromValue:5 unit:NSLengthFormatterUnitMeter]); l.unitStyle = NSFormattingUnitStyleLong; NSLog(@"%@ %@ %@", [l stringFromValue:1234.5678 unit:NSLengthFormatterUnitFoot], [l stringFromValue:1 unit:NSLengthFormatterUnitInch], [l unitStringFromValue:2 unit:NSLengthFormatterUnitInch]);
  NSLog(@"%@ | %@ | %@", [NSListFormatter localizedStringByJoiningStrings:@[@"a", @"b", @"c"]], [[NSListFormatter new] stringFromItems:@[@1, @2]], [NSListFormatter localizedStringByJoiningStrings:@[@"x"]]);
  NSRelativeDateTimeFormatter *r = [NSRelativeDateTimeFormatter new]; NSLog(@"%@, %@, %@", [r localizedStringFromTimeInterval:-3600], [r localizedStringFromTimeInterval:300], [r localizedStringForDate:[NSDate dateWithTimeIntervalSince1970:86400 * 3] relativeToDate:[NSDate dateWithTimeIntervalSince1970:0]]);
  NSPersonNameComponents *p = [NSPersonNameComponents new]; p.givenName = @"Ada"; p.familyName = @"Lovelace"; p.namePrefix = @"Dr."; NSLog(@"%@ / %@ / %@", [NSPersonNameComponentsFormatter localizedStringFromPersonNameComponents:p style:NSPersonNameComponentsFormatterStyleDefault options:0], [NSPersonNameComponentsFormatter localizedStringFromPersonNameComponents:p style:NSPersonNameComponentsFormatterStyleLong options:0], [NSPersonNameComponentsFormatter localizedStringFromPersonNameComponents:p style:NSPersonNameComponentsFormatterStyleAbbreviated options:0]);
  NSPersonNameComponents *q = [p copy]; NSLog(@"%d %@", [q isEqual:p], q.middleName);
  NSValueTransformer *u = [NSValueTransformer valueTransformerForName:@"Upper"]; NSLog(@"%@ %@", [u transformedValue:@"abc"], [NSValueTransformer valueTransformerNames]);
  @try { [u reverseTransformedValue:@"A"]; } @catch (NSException *e) { NSLog(@"no way back"); }
  NSLog(@"%@ %@", [[NSValueTransformer valueTransformerForName:NSNegateBooleanTransformerName] transformedValue:@YES], [[NSValueTransformer valueTransformerForName:NSIsNilTransformerName] transformedValue:nil]);
  NSSortDescriptor *s = [NSSortDescriptor sortDescriptorWithKey:@"length" ascending:NO]; NSLog(@"%ld %@ %d", (long)[s compareObject:@"a" toObject:@"bbb"], NSStringFromSelector(s.selector), [s.reversedSortDescriptor ascending]);
  NSLog(@"%d %d", [NSPredicate conformsToProtocol:@protocol(NSSecureCoding)], [NSUnitLength.meters isKindOfClass:[NSDimension class]]);
} return 0; }
