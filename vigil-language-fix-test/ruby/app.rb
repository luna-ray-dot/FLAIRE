require 'sinatra/base'
require 'addressable/uri'

class ReportApp < Sinatra::Base
  set :host_authorization, permitted_hosts: []

  get '/report' do
    name = Addressable::URI.unencode_component(params[:name].to_s)
    `ls reports/#{name}`
  end

  get '/health' do
    'ok'
  end
end
