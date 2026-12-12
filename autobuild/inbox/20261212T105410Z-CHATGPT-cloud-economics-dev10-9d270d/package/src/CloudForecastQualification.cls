/* Cloud Economics v0.1-dev10: walk-forward price forecast qualification.
 * PAPER_ONLY. A statistical prediction never proves a quote, capacity,
 * entitlement, execution deadline, or a cloud-purchase authority.
 * No dependency on Python or a parallel numerical algorithm.
 */
::class CloudForecastQualification public
::constant API 'cloud.economics.forecast-qualification/0.1'
::constant MODE 'PAPER_ONLY'

::method evaluate
  use strict arg offerId, history, horizonSeconds, now=9999999999
  numeric digits 30
  assessment=.directory~new
  assessment['model']='ewma_slope_v1_walk_forward'
  assessment['status']='INSUFFICIENT_HISTORY'
  assessment['reason']='requires at least 10 sorted observations and 5 valid test folds'
  assessment['observations']=0
  assessment['folds']=0
  assessment['mae_model']='NA'
  assessment['mae_naive']='NA'
  assessment['skill']='NA'
  assessment['prediction']='NA'
  assessment['confidence']=0
  assessment['mode']='PAPER_ONLY'
  if datatype(horizonSeconds,'N')==0 then return self~invalid(assessment,'invalid horizon')
  if horizonSeconds+0<=0 then return self~invalid(assessment,'nonpositive horizon')
  if datatype(now,'N')==0 then return self~invalid(assessment,'invalid cutoff')
  if history==.nil then return assessment
  samples=.array~new
  /* Process complete caller input; reject conflicting same-time rates and
   * implausible data rather than silently using a subset. */
  do s over history
    if s['id']\=offerId then iterate
    ts=s['ts']; price=s['rate']
    if datatype(ts,'W')==0 | datatype(price,'N')==0 then ,
      return self~invalid(assessment,'invalid timestamp or tariff')
    if ts+0<0 | price+0<0 then return self~invalid(assessment,'negative observation')
    if ts+0>now then iterate
    if samples~items>=512 then return self~invalid(assessment,'history exceeds bounded 512-sample window')
    samples~append(s)
  end
  n=samples~items
  assessment['observations']=n
  /* Do not rely on arrival order. A retained market feed can arrive late. */
  do i=1 to n
    do j=i+1 to n
      if (samples[j]['ts']+0)<(samples[i]['ts']+0) then do
        tmp=samples[i]; samples[i]=samples[j]; samples[j]=tmp
      end
    end
  end
  do i=2 to n
    if (samples[i]['ts']+0)==(samples[i-1]['ts']+0) then do
      if (samples[i]['rate']+0)\=(samples[i-1]['rate']+0) then ,
        return self~invalid(assessment,'conflicting price for same time')
      return self~invalid(assessment,'duplicate timestamp; deduplicate at source')
    end
  end
  if n<10 then return assessment
  predictor=.CloudPriceForecast~new
  totalModel=0; totalNaive=0; tests=0
  train=.array~new
  do i=1 to n
    if i>=5 then do
      dt=(samples[i]['ts']+0)-(samples[i-1]['ts']+0)
      /* Hold-out outcome must be the *requested* horizon, not a different
       * interval guessed from irregular samples. */
      if dt==horizonSeconds+0 then do
        forecast=predictor~estimate(offerId,train,horizonSeconds,samples[i-1]['ts']+0)
        if forecast['count']>=4 & forecast['price']>0 then do
          actual=samples[i]['rate']+0
          naive=samples[i-1]['rate']+0
          totalModel=totalModel+abs(actual-(forecast['price']+0))
          totalNaive=totalNaive+abs(actual-naive)
          tests=tests+1
        end
      end
    end
    train~append(samples[i])
  end
  assessment['folds']=tests
  if tests<5 then do
    assessment['status']='IRREGULAR_SAMPLING'
    assessment['reason']='fewer than 5 exact-horizon holdouts'
    return assessment
  end
  assessment['mae_model']=totalModel/tests
  assessment['mae_naive']=totalNaive/tests
  if totalNaive=0 then do
    assessment['status']='NO_PREDICTIVE_SKILL'
    assessment['reason']='zero naive error: trend has no demonstrable advantage'
    return assessment
  end
  skill=(totalNaive-totalModel)/totalNaive
  assessment['skill']=skill
  if skill<0.05 then do
    assessment['status']='NO_PREDICTIVE_SKILL'
    assessment['reason']='out-of-sample MAE does not beat persistence by 5 percent'
    return assessment
  end
  future=predictor~estimate(offerId,samples,horizonSeconds,now)
  if future['count']<4 | future['confidence']<=0 | future['price']<=0 then do
    assessment['status']='NO_PREDICTIVE_SKILL'
    assessment['reason']='latest prediction unavailable or nonpositive'
    return assessment
  end
  assessment['status']='QUALIFIED'
  assessment['reason']='walk-forward MAE beats same-horizon persistence'
  assessment['prediction']=future['price']
  assessment['confidence']=future['confidence']
  return assessment

::method invalid private
  use strict arg assessment, reason
  assessment['status']='INVALID_HISTORY'
  assessment['reason']=reason
  return assessment

::requires 'CloudEconomics.cls'
