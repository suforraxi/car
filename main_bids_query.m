% 1. Index the entire BIDS directory
BIDS = bids.layout('/Volumes/CrucialX6/matteo/car_bids');

% 2. Query for specific subjects, sessions, or runs
% This returns a list of files matching your criteria
filter = struct();
filter.sub = {'0[1-9]'};
filter.ses = {'0[0-3]'};
filter.extension = {'.edf'};
files = bids.query(BIDS, 'data', filter);

% 3. Loop through the resulting file list to load with FieldTrip
for i = 1:1%length(files)
    disp(files{i})
    cfg = [];
    cfg.dataset = files{i};
    data = ft_preprocessing(cfg);
end

disp(data)