for(const r of data){
 r.yr=r.event_day.slice(0,4)||'Undated';r.ym=r.event_day.slice(0,7);
 r.coverage=r.jobs===''?'Percentage only':'Count reported';
}
const filters=[['yr','Year'],['country','Country'],['industry','Industry'],['coverage','Reporting coverage']];
const columns=[['source_id','Record'],['event_day','Event date'],['company','Company'],['country','Country'],['city','Location'],['industry','Industry'],['jobs','Jobs'],['workforce_share','Workforce share']];
const example={yr:'Undated'};
function calculate(rows,v){
 const measured=rows.filter(r=>r.jobs!==''),dated=measured.filter(r=>r.ym),missing=measured.filter(r=>!r.ym);
 const jobs=sum(measured,'jobs'),timeSum=sum(dated,'jobs'),unplaced=sum(missing,'jobs');
 const stats=[['Reported jobs',measured.length?number(jobs):'Unknown','Known headcounts only'],['Events',number(rows.length),number(rows.length-measured.length)+' percentage only'],
 ['Count coverage',percent(measured.length/rows.length),number(measured.length)+' with job counts'],['Undated jobs',number(unplaced),'Outside monthly figures']];
 const note=!measured.length?'No headcount was reported for these events. Percentages cannot be added across companies.':
  number(timeSum)+' dated job losses + '+number(unplaced)+' without dates = '+number(jobs)+' reported losses.'+
  (missing.length===1?' The undated event belongs to '+missing[0].company+' (source record '+missing[0].source_id+').':'');
 function ranking(key,title){
  const items=group(measured,key).map(([k,g])=>[k,sum(g,'jobs'),number(sum(g,'jobs')),number(g.length)+' with counts']).sort((a,b)=>b[1]-a[1]).slice(0,6);
  return bars(title,items.length?'Reported losses, scaled to the highest total':'No headcounts available',items,items[0]?.[1])
 }
 const series=monthly(dated,'jobs',v.yr,a=>a.length?number(sum(a,'jobs'))+' reported job losses':'No known count');
 const charts=timeline('Dated job losses',series,number)+ranking('industry','Industries')+ranking('company','Companies')+ranking('country','Countries');
 return {stats,note,charts}
}
