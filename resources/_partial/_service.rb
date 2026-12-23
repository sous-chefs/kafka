# frozen_string_literal: true

property :service_name, String, default: 'kafka'
property :automatic_start, [true, false], default: false
property :automatic_restart, [true, false], default: false
property :ulimit_file, [Integer, String, nil], default: nil
property :kill_timeout, [Integer, String], default: 10

property :restart_policy, String, equal_to: %w(no on-failure always), default: 'on-failure'
property :restart_delay, Integer, callbacks: { 'must be nonnegative' => proc { |n| n >= 0 } }
property :memory_max, Integer, callbacks: { 'must be positive' => proc(&:positive?) }
