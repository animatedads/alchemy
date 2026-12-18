numeric digits 40
def=.CommonParts~dcMotorSmall
bad=.directory~new
signal on syntax name expected
binding=.CatalogBrushedDCMotorBinding~new(def,'M.BAD',bad)
say 'FAIL: catalog motor accepted a non-electromechanical transducer'
exit 1
expected:
say 'REXX-TRONICS CATALOG MOTOR TRANSDUCER FAIL-CLOSED: OK'
exit 0
::requires 'RexxTronicsMotors.cls'
