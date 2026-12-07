%% Segment EMG dataset into movements and repetitions

clear;
clc;
close all;

%% Settings

inputFolder = 'Reduced_dataset';

Fs = 2000;
Exercise = 17;
Repetitions = 6;
channels = [1 2];

%% Load dataset

files = dir(fullfile(inputFolder, '**', ...
    'S1_E1_A1_reduced.mat'));

data = load(fullfile(files(1).folder, files(1).name));

emg = double(data.emg(:, channels));

labels = data.stimulus(:);

%% Segment movements

segments = cell(Exercise, Repetitions);

for movement = 1:Exercise

    % Find samples belonging to current movement
    active = labels == movement;

    % Find start and end of each repetition
    edges = diff([0; double(active); 0]);

    startIdx = find(edges == 1);
    endIdx = find(edges == -1) - 1;

    numDetected = length(startIdx);

    fprintf('Movement %2d: %d repetitions\n', ...
        movement, numDetected);

    if numDetected ~= Repetitions
        warning('Unexpected repetition count for movement %d', ...
            movement);
    end

    for rep = 1:min(numDetected, Repetitions)

        segments{movement, rep} = ...
            emg(startIdx(rep):endIdx(rep), :);

    end

end

%% Verify segmentation

numExpected = Exercise * Repetitions;
numDetected = sum(~cellfun(@isempty, segments(:)));

fprintf('\n--- Segmentation summary ---\n');
fprintf('Expected repetitions: %d\n', numExpected);
fprintf('Extracted repetitions: %d\n', numDetected);

if numDetected == numExpected
    fprintf('SUCCESS: All repetitions extracted!\n');
else
    warning('Incorrect number of repetitions!');
end

%% Visualize selected movement and repetition

selectedMovement = 9;
selectedRep = 3;

signal = segments{selectedMovement, selectedRep};

t = (0:size(signal,1)-1)' / Fs;

figure;

subplot(2,1,1);
plot(t, signal(:,1), 'b');
title('Flexor digitorum');
ylabel('Amplitude');
grid on;

subplot(2,1,2);
plot(t, signal(:,2), 'Color', [0.85 0.33 0.1]);
title('Extensor digitorum');
ylabel('Amplitude');
xlabel('Time [s]');
grid on;

sgtitle(sprintf('Movement %d - Repetition %d', ...
    selectedMovement, selectedRep));
