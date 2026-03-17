function dataBySession = load_bids_runs_fieldtrip(bids_root, subject, bids_modality, customFcn)
% load_bids_runs_fieldtrip Loads run-01 for sessions 00..03 from a BIDS dataset using FieldTrip
%
% Inputs:
%   bids_root    - root folder of BIDS dataset (string)
%   subject      - subject label without "sub-" prefix, e.g. '01' (string)
%   bids_modality- modality folder name, e.g. 'eeg', 'ieeg', 'meg' (string)
%   customFcn    - function handle to apply to each loaded raw FT data (signature: out = customFcn(ftData))
%
% Output:
%   dataBySession - cell array (4x1) with outputs from customFcn for each session
%
% Example:
%   out = load_bids_runs_fieldtrip('/data/bids','01','eeg',@(d) d);

% Validate inputs minimally
if nargin < 4
    error('All four inputs (bids_root, subject, bids_modality, customFcn) are required.');
end
if ~ischar(bids_root) && ~isstring(bids_root)
    error('bids_root must be a string.');
end
if ~ischar(subject) && ~isstring(subject)
    error('subject must be a string.');
end
if ~ischar(bids_modality) && ~isstring(bids_modality)
    error('bids_modality must be a string.');
end
if ~isa(customFcn,'function_handle')
    error('customFcn must be a function handle.');
end

bids_root = char(bids_root);
subject = char(subject);
bids_modality = char(bids_modality);

% Sessions 00..03
sessions = arrayfun(@(x) sprintf('%02d',x), 0:3, 'UniformOutput', false);
dataBySession = cell(numel(sessions),1);

% Add FieldTrip to path if not already present (user should ensure ft is available)
if exist('ft_defaults','file') == 2
    ft_defaults; %#ok<*NASGU>
else
    warning('FieldTrip not found on path. Ensure FieldTrip is installed and on MATLAB path.');
end

for i = 1:numel(sessions)
    sess = sessions{i};
    % Construct BIDS file pattern for run-01 within given session and subject
    % Example relative path: sub-01/ses-00/eeg/sub-01_ses-00_task-*_run-01_eeg.* 
    % We'll search for files matching run-01 in the modality folder.
    sessDir = fullfile(bids_root, sprintf('sub-%s',subject), sprintf('ses-%s',sess), bids_modality);
    if ~isfolder(sessDir)
        warning('Session directory not found: %s. Skipping session %s.', sessDir, sess);
        dataBySession{i} = [];
        continue;
    end

    % List files containing 'run-01' in their filename
    listing = dir(fullfile(sessDir, sprintf('*run-01*')));
    if isempty(listing)
        warning('No run-01 files found in %s. Skipping session %s.', sessDir, sess);
        dataBySession{i} = [];
        continue;
    end

    % Prefer common raw data extensions; choose first valid file
    validExt = {'.edf', '.bdf', '.vhdr', '.eeg', '.set', '.fif', '.ds', '.mff', '.dat'};
    chosenFile = '';
    for j = 1:numel(listing)
        [~,~,ext] = fileparts(listing(j).name);
        if any(strcmpi(ext, validExt))
            chosenFile = fullfile(listing(j).folder, listing(j).name);
            break;
        end
    end
    if isempty(chosenFile)
        % if none matched known extensions, pick the first file
        chosenFile = fullfile(listing(1).folder, listing(1).name);
    end

    % Use ft_preprocessing or modality-specific read if needed.
    % We'll build a basic cfg for ft_preprocessing that points to the dataset file.
    cfg = [];
    cfg.dataset = chosenFile;

    try
        ftData = ft_preprocessing(cfg);
    catch ME
        warning('ft_preprocessing failed for %s: %s', chosenFile, ME.message);
        dataBySession{i} = [];
        continue;
    end

    % Apply user-provided custom function to the loaded raw data
    try
        dataBySession{i} = customFcn(ftData);
    catch ME
        warning('customFcn failed for session %s with file %s: %s', sess, chosenFile, ME.message);
        dataBySession{i} = [];
    end
end
end
% Helper script to call load_bids_runs_fieldtrip for a subject.
% Adjust variables below as needed and run this script from MATLAB.
bids_root = '/Volumes/CrucialX6/matteo/car_bids';    % <-- set your BIDS root folder
subject   = {'01', '02'};               % <-- subject label without 'sub-' prefix
bids_modality = 'eeg';          % <-- modality folder ('eeg','ieeg','meg', ...)
% Example custom function: return the raw FieldTrip data unchanged
customFcn = @(d) d;

% Call the function and store outputs
for i=1:numel(subject)
    dataBySession{i} = load_bids_runs_fieldtrip(bids_root, subject{i}, bids_modality, customFcn);
end
% Display summary
for s = 1:numel(dataBySession)
    if isempty(dataBySession{s})
        fprintf('Session %02d: no data\n', s-1);
    else
        fprintf('Session %02d: loaded data (class: %s)\n', s-1, class(dataBySession{s}));
    end
end

