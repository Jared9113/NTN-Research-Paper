function ord = rr_order(cfg, scn)
% Service order of the messages: paging before registration, then the tie-break.
% 'fifo'     : earliest arrival first, as the paper states (Section III-B).
% 'original' : what simulate_*_run.m really does. They call
%              sortrows([priority, time], [-1 1]); the 2nd argument lists COLUMN
%              numbers, so it sorts on column 1 twice and never on time. Ties stay
%              in queue order, i.e. by UE index. FIFO would need [-1 2].
if strcmp(cfg.tie, 'fifo'), [~, ord] = sortrows([scn.prio, scn.torig], [-1 2]);
else, [~, ord] = sort(-scn.prio); end                % stable sort
end
