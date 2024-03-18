dir_old = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus\K0135';
dir_new = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus\K0136';
cd(dir_old);

files = dir('K0135_2024????-??????_Cam16*.*');
for i_file = 1:numel(files)
    old_name = files(i_file).name;
%     new_name = old_name([1:6, 8:end]);
    new_name = [old_name(1:4), '6', old_name(6:end)];
    fprintf('%s -> %s\n', old_name, new_name)
    movefile(old_name, fullfile(dir_new, new_name));
end