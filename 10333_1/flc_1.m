warning('off', 'all');  % Turn off all warnings

T = 0.01;
a = 0.3;
ke = 1.2;
k1 = 1000;



stopTime = '10';  % Set the desired stop time in seconds
simOut = sim('model_simul', 'StopTime', stopTime);  % Run the simulation




t = simOut.tout;         % Time vector

y = simOut.simout.Data(:, 2);  % Extract the second column of the data

% Extract a single column of y (choose the first output here)
  



% Calculate rise time and overshoot
info = stepinfo(y, t);
riseTime = info.RiseTime;
overshoot = info.Overshoot;

% Display results
disp(['Rise Time: ', num2str(riseTime)]);
disp(['Overshoot: ', num2str(overshoot), '%']);

% Plot the system response for the selected output
figure;
plot(t, y);
xlabel('Time (seconds)');
ylabel('Output');
title('System Response (Single Output)');
grid on;

