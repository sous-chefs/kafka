# frozen_string_literal: true

require 'spec_helper'

describe 'Kafka instance controls' do
  step_into :kafka_broker, :kafka_config, :kafka_service
  platform 'ubuntu', '24.04'

  context 'custom instance' do
    recipe do
      kafka_broker 'broker' do
        broker_config('log_dirs' => ['/var/data', '/var/other'], 'metadata.log.dir' => '/var/meta')
        format_storage true
        cluster_id 'cluster-id'
        server_mode '0640'
        env_mode '0600'
        restart_policy 'always'
        restart_delay 0
        memory_max 1024
        log4j_config(root_logger: 'WARN', loggers: { app: { level: 'INFO', appender: %w(console disk), additivity: false } })
      end
    end

    it { is_expected.to create_directory('/var/meta') }
    it { is_expected.to create_directory('/var/data') }
    it { is_expected.to create_file('/etc/default/kafka').with(mode: '0600') }
    it { is_expected.to create_template('/opt/kafka/config/server.properties').with(mode: '0640') }
    it { is_expected.to render_file('/opt/kafka/config/server.properties').with_content('log.dirs=/var/data,/var/other') }
    it { is_expected.to render_file('/opt/kafka/config/log4j.properties').with_content('log4j.logger.app=INFO, console, disk') }
    it { is_expected.to render_file('/opt/kafka/config/log4j.properties').with_content('log4j.additivity.app=false') }

    it 'applies service policies' do
      expect(chef_run.systemd_unit('kafka.service').content['Service']).to include('Restart' => 'always', 'RestartSec' => '0', 'MemoryMax' => '1024M')
    end

    it 'formats incomplete layouts using separate arguments' do
      expect(chef_run.execute('format kafka storage for broker').command).to include('-t', 'cluster-id', '-c')
    end

    it 'skips complete layouts' do
      allow(File).to receive(:file?).and_call_original
      %w(/var/data /var/other /var/meta).each { |dir| allow(File).to receive(:file?).with("#{dir}/meta.properties").and_return(true) }
      is_expected.not_to run_execute('format kafka storage for broker')
    end
  end

  context 'with a single log directory' do
    recipe do
      kafka_broker 'single' do
        broker_config 'log.dir' => '/srv/one'
      end
    end
    it { is_expected.to create_directory('/srv/one') }
  end

  context 'with independent service actions' do
    recipe do
      kafka_service 'custom' do
        action :disable
      end
    end
    it { is_expected.to disable_systemd_unit('kafka.service') }
    it { is_expected.not_to stop_systemd_unit('kafka.service') }
  end

  context 'without a usable cluster id' do
    recipe do
      kafka_broker 'blank' do
        format_storage true
        cluster_id ' '
      end
    end
    it { expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /cluster_id/) }
  end
end
