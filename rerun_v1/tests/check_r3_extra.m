cd(fullfile(fileparts(mfilename('fullpath')),'..'));
a=load('results/part_R3.mat'); b=load('results_small_refactor/part_R3.mat'); e=true; n=0;
for f=fieldnames(b)', if isfield(b.(f{1}),'V'), n=n+1; e=e && isequaln(a.(f{1}).V(1:5,:,:),b.(f{1}).V); end, end
fprintf('R3 runs 1-5 repeat bit-identical: %d (%d groups)\n',e,n);
m=rr_metric_names(); ib=strcmp(m,'delay_old');
o=load('results/part_R1.mat');
for k=[1 5 6 7 8], R=o.(sprintf('load_%d',k)); T=a.(sprintf('load_%d',k)); for s={'FRS2','DAARS'}, i=strcmp(R.names,s{1}); j=strcmp(T.names,s{1}); u=strcmp(m,'util'); v=strcmp(m,'delay_ms'); fprintf('load %d %s old delay %.4f new %.4f util %.3f\n',k,s{1},mean(R.V(:,i,ib)),mean(T.V(:,j,v)),mean(T.V(:,j,u))); end, end
c=a.load_8.cfg; dl=[]; ty=[]; for r=1:10, q=rr_scenario(c,1000,r); g=rr_geometry(c,q.UE_pos); [~,X]=rr_run_scheme(c,q,g,rr_scheme('DAARS')); dl=[dl;X.d_ms(X.ok)]; ty=[ty;q.type(X.ok)]; end
fprintf('load_8 DAARS, runs 1-10: paging mean %.4f p95 %.4f | registration mean %.4f p95 %.4f share of reg %.3f\n',mean(dl(ty==1)),prctile(dl(ty==1),95),mean(dl(ty==2)),prctile(dl(ty==2),95),mean(ty==2));
for s={'FRS2'}, dl=[]; ty=[]; for r=1:10, q=rr_scenario(c,1000,r); g=rr_geometry(c,q.UE_pos); [~,X]=rr_run_scheme(c,q,g,rr_scheme('FRS')); dl=[dl;X.d_ms(X.ok)]; ty=[ty;q.type(X.ok)]; end
fprintf('load_8 FRS2, runs 1-10: paging mean %.4f p95 %.4f | registration mean %.4f p95 %.4f\n',mean(dl(ty==1)),prctile(dl(ty==1),95),mean(dl(ty==2)),prctile(dl(ty==2),95)); end
% full pass: is the extra mean delay only the messages that arrive before link-up?
c=a.dur_862p1.cfg; x=[]; y=[]; for r=1:200, q=rr_scenario(c,1000,r); g=rr_geometry(c,q.UE_pos); [~,X]=rr_run_scheme(c,q,g,rr_scheme('FRS')); k=find(X.ok); w=g.link(X.a0(k)+(q.ue(k)-1)*g.T); x=[x;X.d_ms(k(w))]; y=[y;X.d_ms(k(~w))]; end
fprintf('862.1 s FRS2 on 1 ms grid: linked on arrival mean %.5f (n=%d), not yet linked %.3f%% mean %.3f s, all %.5f\n',mean(x),numel(x),100*numel(y)/(numel(x)+numel(y)),mean(y),mean([x;y]));
exit
