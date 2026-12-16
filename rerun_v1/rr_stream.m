function st = rr_stream(purpose, base, r)
% One independent mt19937ar stream per (purpose, run). mt19937ar has no
% substreams in R2019a, so separate seeds are used: base + r + 1e6*(k-1).
names = {'layout','arrivals','fading','decoding','fading_reps','trem','mix','holdnoise','poserr'};
k = find(strcmp(purpose, names));
if isempty(k), error('rr_stream:name','unknown stream %s', purpose); end
st = RandStream('mt19937ar', 'Seed', base + r + 1e6*(k-1));
end
