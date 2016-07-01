#!/usr/bin/env ruby
require 'rubygems'
require 'hpricot'
require 'gollum'
require 'gollum-lib'
require 'i18n'
require 'pandoc-ruby'


SOURCE = 'PyCav-20160701131522.xml'
TARGET = '.'
DESTINATION_FORMAT = :markdown

I18n.config.available_locales = :en  # just to make it shut up, we want to use a static method anyway

wiki = Gollum::Wiki.new(TARGET)

file = File.open(SOURCE, 'r')

doc = Hpricot(file)

doc.search('/mediawiki/page').each do |page|
  title = I18n.transliterate(page.at('title').inner_text)

  page.search('revision').each do |revision|
    revision_id = revision.at('id').inner_text
    author = revision.at('contributor/username').inner_text
    original_time = revision.at('timestamp').inner_text
    comment = revision.at('comment') && revision.at('comment').inner_text

    begin
      content = PandocRuby.convert(revision.at('text').inner_text, :from => :mediawiki, :to => DESTINATION_FORMAT)
    rescue
      print '!'
      next
    end

    commit = {
      message: "#{comment}

Import from #{SOURCE} (rev #{revision_id})
Original modification made at #{original_time}",
      name:    author,
      email:   "#{author.tr(' ', '_')}@#{SOURCE}"
    }

    page = wiki.page(title)

    if page
      wiki.update_page(page, page.name, DESTINATION_FORMAT, content, commit)
      print '.'
    else
      wiki.write_page(title, DESTINATION_FORMAT, content, commit)
      puts
      puts title
    end
  end
end

puts
puts 'Done!'
file.close
