# Test script for solo and group play flows
require 'rails'

puts "\n=== Testing Solo Reflection Flow ==="
begin
  # 1. Create a solo session
  galaxy = Galaxy.first
  session_solo = Session.create!(mode: "solo", player_count: 1)
  puts "✓ Created solo session ##{session_solo.id}"

  # 2. Add a galaxy to the session
  session_solo.add_galaxy(galaxy)
  puts "✓ Added galaxy: #{galaxy.name}"

  # 3. Get a question using the rotation service
  service = QuestionRotationService.new(session: session_solo, galaxy: galaxy)
  question = service.next_question

  if question
    puts "✓ Got question: #{question.content[0..50]}..."

    # 4. Create a reflection (simulating user input)
    reflection = session_solo.reflections.create!(
      question_id: question.id,
      note: "Test reflection content",
      reflection_type: "note"
    )
    puts "✓ Created reflection ##{reflection.id}"

    # 5. Mark question as used
    question.mark_as_used!
    puts "✓ Marked question as used"

    # 6. Get next question
    next_question = service.next_question
    if next_question
      puts "✓ Got next question: #{next_question.content[0..50]}..."
    else
      puts "✓ No more questions - session would complete"
    end

    # 7. Complete the session
    session_solo.complete!
    puts "✓ Session completed"
  else
    puts "✗ ERROR: No questions available!"
  end

rescue => e
  puts "✗ ERROR in solo flow: #{e.message}"
  puts e.backtrace.first(5)
end

puts "\n=== Testing Group Play Flow ==="
begin
  # 1. Create a group session
  galaxy = Galaxy.last
  session_group = Session.create!(mode: "group", player_count: 3)
  puts "✓ Created group session ##{session_group.id} with 3 players"

  # 2. Add a galaxy
  session_group.add_galaxy(galaxy)
  puts "✓ Added galaxy: #{galaxy.name}"

  # 3. Simulate rotation through players
  current_player = 1

  3.times do |i|
    service = QuestionRotationService.new(session: session_group, galaxy: galaxy)
    question = service.next_question

    if question
      puts "✓ Player #{current_player}: Got question: #{question.content[0..50]}..."

      # In group mode, we don't save reflections, just mark as used
      # But we need to track that the question was asked
      # Let's see if the controller creates any reflection records

      # Simulate advancing to next player
      current_player = current_player < 3 ? current_player + 1 : 1
      puts "  → Next player: #{current_player}"
    else
      puts "✓ No more questions available"
      break
    end
  end

  # 4. Complete the session
  session_group.complete!
  puts "✓ Group session completed"

rescue => e
  puts "✗ ERROR in group flow: #{e.message}"
  puts e.backtrace.first(5)
end

puts "\n=== Testing Random Mode ==="
begin
  # Test random mode (questions from multiple galaxies)
  session_random = Session.create!(mode: "solo", player_count: 1)
  puts "✓ Created random mode session ##{session_random.id}"

  # Get questions from random galaxies
  service = QuestionRotationService.new(session: session_random, galaxy: nil)

  3.times do |i|
    question = service.next_question
    if question
      puts "✓ Question #{i+1} from: #{question.galaxy.name}"

      # Add the galaxy if in random mode (simulating controller behavior)
      session_random.add_galaxy(question.galaxy)

      # Create reflection
      session_random.reflections.create!(
        question_id: question.id,
        reflection_type: "skip"
      )
      question.mark_as_used!
    else
      puts "No more questions available"
      break
    end
  end

  puts "✓ Visited #{session_random.galaxies.count} galaxies"

rescue => e
  puts "✗ ERROR in random mode: #{e.message}"
  puts e.backtrace.first(5)
end

puts "\n=== Test Summary ==="
puts "Total sessions created: #{Session.count}"
puts "Total reflections created: #{Reflection.count}"
puts "Sessions by mode: solo=#{Session.where(mode: 'solo').count}, group=#{Session.where(mode: 'group').count}"