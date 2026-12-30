# frozen_string_literal: true

# Swarm campaign metric: API v3 work-package serialization throughput.
#
# One op = one WorkPackage serialized through
# ::API::V3::WorkPackages::WorkPackageRepresenter (the same per-item path the
# production list endpoint takes for every work package it renders).
#
# The harness runs an untimed warmup pass, then SWARM_PASSES timed passes over
# a fixed 100-WP set inside ONE rails runner process, so the ~28 s Rails boot
# is amortized. It writes exactly one {"value": ops_per_s} to SWARM_VALUE_FILE.
#
# A semantics guard compares the first 5 WPs' serialized JSON against
# bench/golden_digest.txt (recorded on the pristine tree). Any mismatch
# aborts before timing, so a "faster" candidate that changes output is
# rejected by the metric itself.
#
# The digest is state-independent: before hashing, values that track database
# row identity or mutable timestamps are stripped (id, lockVersion,
# createdAt, updatedAt) and digit runs inside href values are replaced with
# "N". Those fields shift across cluster rebuilds while the representer's
# semantic payload is unaffected, so removing them keeps the guard both
# strict about semantics and stable across independent evaluator clusters.
require 'digest'
require 'json'

golden = File.read(File.expand_path('golden_digest.txt', __dir__)).strip

admin = User.admin.first or raise 'no admin user'
project = Project.find_by(identifier: 'bench') or raise 'no bench project'
wps = WorkPackage.where(project: project).order(:id).limit(100).to_a
raise "bench set too small (#{wps.size}/100)" unless wps.size == 100

VOLATILE_KEY = /\A(id|lockVersion|createdAt|updatedAt)\z/

canonicalize = lambda do |obj|
  case obj
  when Hash
    out = {}
    obj.each do |key, value|
      next if key.match?(VOLATILE_KEY)
      out[key] = if key == 'href' && value.is_a?(String)
                   value.gsub(%r{/\d+}, '/N')
                 else
                   canonicalize.call(value)
                 end
    end
    out
  when Array then obj.map { |entry| canonicalize.call(entry) }
  else obj
  end
end

serialize = lambda do |wp|
  ::API::V3::WorkPackages::WorkPackageRepresenter.create(wp, current_user: admin).to_json
end

# Canonicalization is guard-only: the timed loop must measure serialization,
# not the digest machinery.
serialize_canonical = lambda do |wp|
  JSON.generate(canonicalize.call(JSON.parse(serialize.call(wp))))
end

digest = Digest::SHA256.hexdigest(wps.first(5).map(&serialize_canonical).join("\x00"))
raise "bench: golden mismatch (#{digest})" unless digest == golden

passes = Integer(ENV.fetch('SWARM_PASSES', '2'))
passes.times { wps.each { |wp| serialize.call(wp) } } # warmup (untimed)

t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
count = 0
passes.times do
  wps.each do |wp|
    serialize.call(wp)
    count += 1
  end
end
dt = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0

File.write(ENV.fetch('SWARM_VALUE_FILE'), JSON.generate(value: count / dt) + "\n")
