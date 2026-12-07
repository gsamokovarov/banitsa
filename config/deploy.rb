# frozen_string_literal: true

config = {
  server: "168.119.247.9",
  app: "banitsa",
  repo: "gsamokovarov/rubybanitsa.com",
  env_file: "/var/lib/banitsa/env_file",
  volumes: { "/var/lib/banitsa/db" => "/rails/db/production", "/var/lib/banitsa/storage" => "/rails/storage" },
  port: 3000,
  host_ports: [3011, 3012],
  health: "/healthz",
}

Hamal.deploy config do
  command :deploy, "Deploy the app to the server" do
    build
    run "/rails/bin/rails db:migrate"

    rollout do |port|
      nginx.render "/etc/nginx/banitsa.conf.template", ACTIVE_RAILS_PORT: port
      nginx.reload
    end
  end

  command :console, "Run Rails console in the deployed image" do
    run "/rails/bin/rails console", tty: true
  end

  command :backup, "Download the SQLite database", aliases: [:dump] do
    download "/var/lib/banitsa/db/data.sqlite3", "data.sqlite3"
  end
end
