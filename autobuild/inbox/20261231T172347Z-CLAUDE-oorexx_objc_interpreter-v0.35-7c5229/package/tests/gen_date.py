#!/usr/bin/env python3
# gen_date.py SEED: a program of random dates, zones, formats and calendar sums, for the native library and the interpreter.
import random,sys
R=random.Random(int(sys.argv[1])); C=R.choice
Z=['America/New_York','Europe/London','Asia/Tokyo','Australia/Sydney','America/Sao_Paulo','Asia/Kolkata','Europe/Paris','America/Los_Angeles','Pacific/Auckland','Africa/Cairo','America/St_Johns','GMT','Asia/Tehran','Europe/Dublin','Australia/Lord_Howe','America/Santiago','Asia/Kathmandu','Europe/Moscow','America/Havana']
def when(): return R.randrange(10000000,2200000000)+C([0,0,.5,.25])
P=['yyyy-MM-dd HH:mm:ss Z','EEE, d MMM yyyy h:mm a z','EEEE d MMMM y','yy/M/d H:m:s.SSS',"yyyy-MM-dd'T'HH:mm:ssXXXXX",'MMM d, y zzzz','D w W E e','Q QQQ QQQQ y','YYYY ww','k K A','G GGGG','MMMMM EEEEE',"h 'o''clock' a",'xxx OOOO','LLLL ccc','F g','yyyyMMddHHmmss']
U=[('NSCalendarUnitYear','year'),('NSCalendarUnitMonth','month'),('NSCalendarUnitDay','day'),('NSCalendarUnitHour','hour'),('NSCalendarUnitMinute','minute'),('NSCalendarUnitSecond','second'),('NSCalendarUnitWeekday','weekday'),('NSCalendarUnitWeekdayOrdinal','weekdayOrdinal'),('NSCalendarUnitWeekOfMonth','weekOfMonth'),('NSCalendarUnitWeekOfYear','weekOfYear'),('NSCalendarUnitYearForWeekOfYear','yearForWeekOfYear'),('NSCalendarUnitEra','era')]
D=U[:6]; b=[]
def date(): return '[NSDate dateWithTimeIntervalSince1970:%s]'%when()
def show(e,t='%.3f'): return 'printf("%s\\n",%s);'%(t,e)
for i in range(30):
    k=R.random(); z='c.timeZone=[NSTimeZone timeZoneWithName:@"%s"];'%C(Z)
    if k<.35:
        L=C(['en_US','en_GB','en_US','en_US_POSIX']); f=C(P)
        b.append('f.locale=[NSLocale localeWithLocaleIdentifier:@"%s"]; f.timeZone=[NSTimeZone timeZoneWithName:@"%s"]; f.dateFormat=@"%s"; { NSString *s=[f stringFromDate:%s]; printf("%s %%s\\n",s.UTF8String);'%(L,C(Z),f,date(),f)+(' NSDate *r=[f dateFromString:s]; printf("%.3f\\n",r?r.timeIntervalSince1970:-1);' if f in(P[0],P[4],'yyyyMMddHHmmss') else '')+' }')
    elif k<.5: us=R.sample(U,R.randint(1,6)); b.append(z+'{ NSDateComponents *x=[c components:%s fromDate:%s]; printf("%s\\n",%s); }'%('|'.join(u[0] for u in us),date(),' '.join(['%ld']*len(us)),','.join('(long)x.'+u[1] for u in us)))
    elif k<.65:
        us=R.sample(D+[U[9]],R.randint(1,3)); b.append(z+'{ NSDateComponents *x=[NSDateComponents new]; %s printf("%%.3f\\n",[[c dateByAddingComponents:x toDate:%s options:0] timeIntervalSince1970]); }'%(' '.join('x.%s=%d;'%(u[1],R.randint(-40,40)) for u in us),date()))
    elif k<.75:
        us=[u for u in D if R.random()<.5] or D[:1]; b.append(z+'{ NSDateComponents *x=[c components:%s fromDate:%s toDate:%s options:0]; printf("%s\\n",%s); }'%('|'.join(u[0] for u in us),date(),date(),' '.join(['%ld']*len(us)),','.join('(long)x.'+u[1] for u in us)))
    elif k<.85:
        b.append(z+'{ NSDateComponents *x=[NSDateComponents new]; x.year=%d; x.month=%d; x.day=%d; x.hour=%d; x.minute=%d; printf("%%.0f\\n",[[c dateFromComponents:x] timeIntervalSince1970]); }'%(R.randint(1971,2037),R.randint(-3,15),R.randint(-5,40),R.randint(4,23),R.randint(0,59)))
    elif k<.92: u=C(['NSCalendarUnitYear','NSCalendarUnitMonth','NSCalendarUnitDay','NSCalendarUnitWeekOfYear','NSCalendarUnitHour']); b.append(z+'{ NSDate *s; NSTimeInterval i; [c rangeOfUnit:%s startDate:&s interval:&i forDate:%s]; printf("%%.0f %%.0f\\n",s.timeIntervalSince1970,i); }'%(u,date()))
    elif k<.96: a=C(['NSCalendarUnitDay inUnit:NSCalendarUnitMonth','NSCalendarUnitDay inUnit:NSCalendarUnitYear','NSCalendarUnitMonth inUnit:NSCalendarUnitYear']); b.append(z+'{ NSDate *d=%s; NSRange r=[c rangeOfUnit:%s forDate:d]; printf("%%lu %%lu %%lu\\n",r.location,r.length,[c ordinalityOfUnit:%s forDate:d]); }'%(date(),a,a))
    else: b.append('{ NSTimeZone *t=[NSTimeZone timeZoneWithName:@"%s"]; NSDate *d=%s; printf("%%ld %%d %%.0f %%s\\n",[t secondsFromGMTForDate:d],[t isDaylightSavingTimeForDate:d],[t daylightSavingTimeOffsetForDate:d],t.name.UTF8String); }'%(C(Z),date()))
print('#import <Foundation/Foundation.h>\nint main(void) { @autoreleasepool {\nNSCalendar *c=[[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian]; c.locale=[NSLocale localeWithLocaleIdentifier:@"en_US"]; c.firstWeekday=%d; c.minimumDaysInFirstWeek=%d; NSDateFormatter *f=[NSDateFormatter new];\n%s\n} return 0; }'%(C([1,1,2]),C([1,1,4]),'\n'.join(b)))
