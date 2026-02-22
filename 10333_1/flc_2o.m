warning('off', 'all');  % Turn off all warnings

T = 0.01;          % Time step
a = 0.3;           % Constant a (not used further in the code)
ke = 1.2;          % Constant ke (not used further in the code)
k1 = 1000;         % Constant k1 (not used further in the code)

simTime = 20;      % Total simulation time
t = 0:T:simTime;   % Time vector

% Initialize reference signal
r = zeros(size(t));

% Define r(t) according to the specified intervals
r(t >= 0 & t < 5) = 50;    % From 0 to 5 sec, r(t) = 50
r(t >= 5 & t < 10) = 20;   % From 5 to 10 sec, r(t) = 20
r(t >= 10) = 40;           % From 10 sec onward, r(t) = 40

% Combine time and signal into a matrix for Simulink
r_signal = [t' r'];
stopTime = '20';  % Set the desired stop time in seconds
simOut = sim('model_simul2o', 'StopTime', stopTime);  % Run the simulation

t2 = simOut.tout;         % Time vector from simulation output
y = simOut.simout.Data(:, 2);  % Extract the second column of the data

% Plot both the input (r) and output (y)
figure;

% Plot the output y
plot(t2, y, 'b', 'LineWidth', 1.5);  % Blue line for output
hold on;                            % Hold the current plot

% Plot the reference input r
plot(t, r, 'r--', 'LineWidth', 1.5);  % Red dashed line for input

% Add labels and title
xlabel('Time (seconds)');
ylabel('Signal Values');
title('System Response: Input vs Output');
grid on;  % Turn on the grid

% Add legend
legend('Output', 'Reference Input', 'Location', 'Best');
