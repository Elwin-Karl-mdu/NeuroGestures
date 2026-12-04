clear;
clc;
close all;

%% Test 1 - Known values

x = [1; -2; 3; -4; 5];

assert(MAV(x) == 3);
assert(abs(RMS(x) - sqrt(11)) < 1e-10);
assert(WL(x) == 24);
assert(ZC(x,0) == 4);
assert(SSC(x,0) == 3);

disp('Test 1 passed');


%% Test 2 - Constant signal

x = -2 * ones(400,1);

assert(MAV(x) == 2);
assert(RMS(x) == 2);
assert(WL(x) == 0);
assert(ZC(x,0) == 0);
assert(SSC(x,0) == 0);

disp('Test 2 passed');


%% Test 3 - Amplitude and frequency

fs = 2000;
N = 400;
t = (0:N-1)' / fs;

x1 = sin(2*pi*50*t + 0.1);
x2 = 2*sin(2*pi*50*t + 0.1);
x3 = sin(2*pi*100*t + 0.1);

X = [x1, x2, x3];

Signal = ["Reference"; "Double amplitude"; ...
          "Double frequency"];

results = table(Signal, MAV(X)', RMS(X)', WL(X)', ...
    ZC(X,0)', SSC(X,0)', ...
    'VariableNames', {'Signal','MAV','RMS','WL','ZC','SSC'});

disp(results);

figure;
plot(t,X);
legend(Signal);
xlabel('Time (s)');
ylabel('Amplitude');
title('Sinusoidal test signals');

% Check double amplitude
assert(abs(MAV(x2) - 2*MAV(x1)) < 1e-10);
assert(abs(RMS(x2) - 2*RMS(x1)) < 1e-10);
assert(abs(WL(x2) - 2*WL(x1)) < 1e-10);
assert(ZC(x2,0) == ZC(x1,0));
assert(SSC(x2,0) == SSC(x1,0));

% Check double frequency
assert(abs(MAV(x3) - MAV(x1)) < 0.01);
assert(abs(RMS(x3) - RMS(x1)) < 1e-10);
assert(abs(WL(x3) - 2*WL(x1)) < 1);
assert(abs(ZC(x3,0) - 2*ZC(x1,0)) <= 1);
assert(SSC(x3,0) == 2*SSC(x1,0));

disp('Test 3 passed');


%% Test 4 - Threshold

x = [0.01; -0.01; 0.01; -0.01; 0.01];

assert(ZC(x,0) == 4);
assert(ZC(x,0.05) == 0);

assert(SSC(x,0) == 3);
assert(SSC(x,0.05) == 0);

disp('Test 4 passed');


%% Test 5 - Multiple channels

X = [1  2;
    -2  2;
     3  2;
    -4  2;
     5  2];

assert(isequal(MAV(X), [3 2]));
assert(all(abs(RMS(X) - [sqrt(11) 2]) < 1e-10));
assert(isequal(WL(X), [24 0]));
assert(isequal(ZC(X,0), [4 0]));
assert(isequal(SSC(X,0), [3 0]));

disp('Test 5 passed');

%% Test 6 - Combined feature extraction

X = [1  2;
    -2  2;
     3  2;
    -4  2;
     5  2];

features = ExtractFeatures(X, 0, 0);

expected = [3, 2, sqrt(11), 2, 24, 0, 4, 0, 3, 0];

assert(isequal(size(features), [1 10]));
assert(all(abs(features - expected) < 1e-10));

disp('Test 6 passed');