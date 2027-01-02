# frozen_string_literal: true

require 'legion/logging'

module Legion
  module TTY
    module Background
      class LlmProbe
        include Legion::Logging::Helper

        PROBE_PROMPT = 'Respond with only: pong'

        def initialize(logger: nil, wait_queue: nil)
          @boot_log = logger
          @wait_queue = wait_queue
        end

        def run_async(queue)
          Thread.new do
            wait_for_bootstrap if @wait_queue
            result = probe_providers
            queue.push({ data: result })
          rescue StandardError => e
            @boot_log&.log('llm_probe', "error: #{e.message}")
            queue.push({ data: { providers: [], error: e.message } })
          end
        end

        private

        def wait_for_bootstrap
          deadline = Time.now + 15
          timed_out = false
          loop do
            break unless @wait_queue.empty?

            if Time.now >= deadline
              timed_out = true
              break
            end

            sleep 0.2
          end
          if timed_out
            @boot_log&.log('llm_probe', 'bootstrap wait timed out')
          else
            @boot_log&.log('llm_probe', 'bootstrap wait complete')
          end
        rescue StandardError => e
          @boot_log&.log('llm_probe', "bootstrap wait error: #{e.message}")
        end

        def probe_providers
          require 'legion/llm'
          require 'legion/settings'
          start_llm
          results = collect_provider_results
          { providers: results }
        end

        def start_llm
          Legion::LLM.start unless Legion::LLM.started?
        rescue StandardError => e
          @boot_log&.log('llm_probe', "LLM start failed: #{e.message}")
        end

        def collect_provider_results
          providers = Legion::LLM.settings[:providers] || {}
          providers.filter_map do |name, config|
            next unless config[:enabled]

            result = ping_provider(name)
            @boot_log&.log('llm_probe', "#{name}: #{result[:status]} (#{result[:latency_ms]}ms)")
            result
          end
        end

        def ping_provider(name)
          start_time = Time.now
          response = Legion::LLM.chat(messages: [{ role: 'user', content: PROBE_PROMPT }], provider: name)
          latency = ((Time.now - start_time) * 1000).round
          { name: name, model: response.routing[:model], status: :ok, latency_ms: latency }
        rescue StandardError => e
          latency = ((Time.now - start_time) * 1000).round
          handle_exception(e, level: :warn, operation: :ping_provider, provider: name)
          { name: name, model: nil, status: :configured, latency_ms: latency, error: e.message }
        end
      end
    end
  end
end
