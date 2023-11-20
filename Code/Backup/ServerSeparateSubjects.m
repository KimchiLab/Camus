%% Get dir info
dir_camus_data = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
files_in_dir = dir(dir_camus_data);
files_in_dir = files_in_dir(~[files_in_dir.isdir]);

%% Prep files
filenames = {files_in_dir.name};
file_id = regexpi(filenames, '(^[A-Z0-9\-]{4,11})_', 'match');
all_id = [file_id{:}];
[all_id, ~, hash_id] = unique(all_id);

tic;
for i_id = 1:max(hash_id)
    temp_dir = upper(all_id{i_id}(1:end-1));
    fprintf('%3d/%3d %s\n', i_id, max(hash_id), temp_dir);
    if ~exist(fullfile(dir_camus_data, temp_dir), 'dir')
        mkdir(fullfile(dir_camus_data, temp_dir));
    end
    if exist(fullfile(dir_camus_data, temp_dir, 'dir'), 'dir')
        rmdir(fullfile(dir_camus_data, temp_dir, 'dir'));
    end
    idx = find(hash_id == i_id);
    for i_file = 1:numel(idx)
        source_filename = filenames{idx(i_file)};
        target_filename = source_filename;
        if sum(ischar(temp_dir))>0
            target_filename(1:numel(temp_dir)) = upper(target_filename(1:numel(temp_dir)));
        end
        % Make just first participant letters uppercase, rest can be lower
%         temp_dir;
%         filenames{idx(i_file)};
%         target_filename;
        movefile(fullfile(dir_camus_data, source_filename), ...
            fullfile(dir_camus_data, temp_dir, target_filename));
    end
    TimeUpdate(i_id, max(hash_id));
end