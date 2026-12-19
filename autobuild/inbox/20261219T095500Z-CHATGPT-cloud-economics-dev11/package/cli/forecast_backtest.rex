/* Explicit read-only native price-forecast backtest, independent of estate IO. */
parse arg offerId historyFile now
if offerId='' | historyFile='' | now='' then do
 say 'Usage: rexx forecast_backtest.rex OFFER_ID HISTORY.tsv EPOCH'
 exit 2
end
numeric digits 30
history=.CloudEconomicIO~read(historyFile)
report=.CloudForecastQualification~new~evaluate(offerId,history,3600,now)
say 'MODEL' report['model'] 'MODE' report['mode']
say 'OFFER' offerId 'STATUS' report['status'] 'REASON' report['reason']
say 'OBSERVATIONS' report['observations'] 'FOLDS' report['folds']
say 'MODEL_MAE' report['mae_model'] 'NAIVE_MAE' report['mae_naive'] 'SKILL' report['skill']
say 'PROJECTION' report['prediction'] 'MODEL_CONFIDENCE' report['confidence']
say 'PRICE_AUTHORITY NONE CAPACITY_AUTHORITY NONE BUY_AUTHORITY NONE'
if report['status']=='INVALID_HISTORY' then exit 3
exit 0
::requires 'CloudForecastQualification.cls'
